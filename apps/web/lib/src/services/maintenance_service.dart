import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MaintenanceState {
  const MaintenanceState({
    required this.signedIn,
    required this.canManage,
    required this.reason,
  });

  final bool signedIn;
  final bool canManage;
  final String reason;
}

class TenantOption {
  const TenantOption({
    required this.universityId,
    required this.displayName,
  });

  final String universityId;
  final String displayName;
}

class TenantAmbiguityException implements Exception {
  const TenantAmbiguityException(this.options);

  final List<TenantOption> options;

  @override
  String toString() {
    return 'Multiple universities match this email domain.';
  }
}

enum PendingLinkCompletionStatus {
  noLinkDetected,
  completed,
  missingPendingEmail,
  tenantMismatch,
}

class PendingLinkCompletionResult {
  const PendingLinkCompletionResult({
    required this.status,
    required this.message,
  });

  final PendingLinkCompletionStatus status;
  final String message;

  bool get isError {
    return status == PendingLinkCompletionStatus.missingPendingEmail ||
        status == PendingLinkCompletionStatus.tenantMismatch;
  }
}

class MaintenanceService {
  MaintenanceService({
    FirebaseAuth? auth,
    FirebaseFunctions? functions,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _functions = functions ?? FirebaseFunctions.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  static const _pendingEmailKey = 'maintenance_pending_email';
  static const _pendingUniversityIdKey = 'maintenance_pending_university_id';

  final FirebaseAuth _auth;
  final FirebaseFunctions _functions;
  final FirebaseFirestore _firestore;

  User? get currentUser => _auth.currentUser;

  Future<String?> getPendingEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pendingEmailKey);
  }

  Future<List<TenantOption>> lookupTenantOptionsForEmail(String email) async {
    final domain = _extractEmailDomain(email.trim().toLowerCase());
    final snapshot = await _firestore
        .collection('universities')
        .where('allowed_email_domains', arrayContains: domain)
        .get();

    return snapshot.docs
        .map(
          (doc) => TenantOption(
            universityId: doc.id,
            displayName: doc.data()['display_name'] as String? ?? doc.id,
          ),
        )
        .toList(growable: false);
  }

  Future<void> sendMaintenanceEmailLink({
    required String email,
    required String activeUniversityId,
    String? selectedUniversityId,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      throw StateError('Email is required.');
    }

    final options = await lookupTenantOptionsForEmail(normalizedEmail);
    if (options.isEmpty) {
      throw StateError('Email domain is not configured for any university.');
    }

    TenantOption resolved;
    if (options.length > 1 && selectedUniversityId == null) {
      throw TenantAmbiguityException(options);
    }

    if (selectedUniversityId != null) {
      final match = options.where((option) => option.universityId == selectedUniversityId);
      if (match.isEmpty) {
        throw StateError('Selected university does not match this email domain.');
      }
      resolved = match.first;
    } else {
      resolved = options.first;
    }

    if (resolved.universityId != activeUniversityId) {
      throw StateError(
        'This email is mapped to ${resolved.displayName}, but the active map is $activeUniversityId. '
        'Switch universities or use an email for this tenant.',
      );
    }

    await _persistPendingEmailLink(email: normalizedEmail, universityId: resolved.universityId);

    final actionCodeSettings = ActionCodeSettings(
      url: _buildContinueUrl(),
      handleCodeInApp: true,
    );

    await _auth.sendSignInLinkToEmail(
      email: normalizedEmail,
      actionCodeSettings: actionCodeSettings,
    );
  }

  Future<PendingLinkCompletionResult> completePendingEmailLinkIfPresent({
    required String activeUniversityId,
  }) async {
    final currentUrl = Uri.base.toString();
    if (!_auth.isSignInWithEmailLink(currentUrl)) {
      return const PendingLinkCompletionResult(
        status: PendingLinkCompletionStatus.noLinkDetected,
        message: 'No email sign-in link detected.',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final pendingEmail = prefs.getString(_pendingEmailKey);
    final pendingUniversityId = prefs.getString(_pendingUniversityIdKey);

    if (pendingEmail == null || pendingEmail.isEmpty) {
      return const PendingLinkCompletionResult(
        status: PendingLinkCompletionStatus.missingPendingEmail,
        message: 'Missing pending email context. Request a new maintenance sign-in link.',
      );
    }

    await _auth.signInWithEmailLink(email: pendingEmail, emailLink: currentUrl);
    await _clearPendingEmailLink();

    if (pendingUniversityId != null && pendingUniversityId != activeUniversityId) {
      await _auth.signOut();
      return const PendingLinkCompletionResult(
        status: PendingLinkCompletionStatus.tenantMismatch,
        message: 'Completed sign-in for a different university tenant. Please reopen the correct map and retry.',
      );
    }

    return const PendingLinkCompletionResult(
      status: PendingLinkCompletionStatus.completed,
      message: 'Maintenance sign-in completed.',
    );
  }

  Future<void> signOut() => _auth.signOut();

  Stream<MaintenanceState> watchMaintenanceState(String universityId) {
    return _auth.authStateChanges().asyncMap((user) async {
      if (user == null) {
        return const MaintenanceState(
          signedIn: false,
          canManage: false,
          reason: 'Not signed in',
        );
      }

      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final universityDoc = await _firestore.collection('universities').doc(universityId).get();
      final university = universityDoc.data();

      if (!userDoc.exists || university == null) {
        return const MaintenanceState(
          signedIn: true,
          canManage: false,
          reason: 'Missing tenant profile',
        );
      }

      final profile = userDoc.data()!;
      final role = profile['role'] as String? ?? 'reporter';
      final userUniversity = profile['university_id'] as String?;
      final subscription = university['subscription_status'] as String? ?? 'inactive';

      final roleAllowed = role == 'maintenance' || role == 'admin';
      final subscriptionAllowed = subscription == 'active' || subscription == 'trial';
      final tenantMatch = userUniversity == universityId;

      final canManage = roleAllowed && subscriptionAllowed && tenantMatch;
      final reason = canManage
          ? 'Authorized'
          : !tenantMatch
              ? 'Tenant mismatch'
              : !roleAllowed
                  ? 'Role is not maintenance/admin'
                  : 'Subscription inactive';

      return MaintenanceState(
        signedIn: true,
        canManage: canManage,
        reason: reason,
      );
    });
  }

  Future<void> setMarkStatus({required String markId, required String targetStatus}) async {
    final callable = _functions.httpsCallable('setMarkStatus');
    await callable.call(<String, dynamic>{
      'markId': markId,
      'targetStatus': targetStatus,
    });
  }

  Future<void> _persistPendingEmailLink({
    required String email,
    required String universityId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingEmailKey, email);
    await prefs.setString(_pendingUniversityIdKey, universityId);
  }

  Future<void> _clearPendingEmailLink() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingEmailKey);
    await prefs.remove(_pendingUniversityIdKey);
  }

  String _buildContinueUrl() {
    final uri = Uri.base;
    return uri.replace(queryParameters: {}).toString();
  }

  String _extractEmailDomain(String email) {
    final at = email.lastIndexOf('@');
    if (at < 0 || at == email.length - 1) {
      throw StateError('Invalid email address.');
    }
    return email.substring(at + 1);
  }
}
