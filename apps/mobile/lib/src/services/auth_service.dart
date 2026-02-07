import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_installations/firebase_app_installations.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_env.dart';
import '../models/registration_state.dart';

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFunctions? functions,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _functions = functions ?? FirebaseFunctions.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  static const _pendingEmailKey = 'pending_email';

  final FirebaseAuth _auth;
  final FirebaseFunctions _functions;
  final FirebaseFirestore _firestore;

  User? get currentUser => _auth.currentUser;

  Future<void> sendEmailLink(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingEmailKey, email.trim().toLowerCase());

    final actionCodeSettings = ActionCodeSettings(
      url: AppEnv.mobileEmailLinkUrl,
      handleCodeInApp: true,
      androidPackageName: AppEnv.androidApplicationId,
      iOSBundleId: AppEnv.iosBundleId,
    );

    await _auth.sendSignInLinkToEmail(email: email, actionCodeSettings: actionCodeSettings);
  }

  Future<void> handlePossibleEmailLink() async {
    final currentUri = Uri.base.toString();
    if (!_auth.isSignInWithEmailLink(currentUri)) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_pendingEmailKey);
    if (email == null || email.isEmpty) {
      return;
    }

    await _auth.signInWithEmailLink(email: email, emailLink: currentUri);
  }

  Future<void> signOut() => _auth.signOut();

  Future<RegistrationState> tryRegisterCurrentDevice({String? selectedUniversityId}) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      return const RegistrationState(isRegistered: false, availableUniversityIds: []);
    }

    final emailDomain = user.email!.split('@').last.toLowerCase();
    final universityMatches = await _firestore
        .collection('universities')
        .where('allowed_email_domains', arrayContains: emailDomain)
        .get();

    if (universityMatches.docs.isEmpty) {
      throw StateError('This email domain is not eligible for any university tenant.');
    }

    final universityIds = universityMatches.docs.map((doc) => doc.id).toList(growable: false);
    if (universityIds.length > 1 && selectedUniversityId == null) {
      return RegistrationState(isRegistered: false, availableUniversityIds: universityIds);
    }

    final resolvedUniversityId = selectedUniversityId ?? universityIds.first;
    final installId = await FirebaseInstallations.instance.getId();

    final callable = _functions.httpsCallable('registerDevice');
    await callable.call(<String, dynamic>{
      'emailDomainResolvedUniversityId': resolvedUniversityId,
      'installationId': installId,
      'platform': Platform.isIOS ? 'ios' : 'android',
      'appVersion': '0.1.0',
    });

    return const RegistrationState(isRegistered: true, availableUniversityIds: []);
  }
}
