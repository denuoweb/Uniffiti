import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_installations/firebase_app_installations.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:geolocator/geolocator.dart';

class SubmissionService {
  SubmissionService({
    FirebaseFunctions? functions,
    FirebaseStorage? storage,
    FirebaseFirestore? firestore,
  })  : _functions = functions ?? FirebaseFunctions.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFunctions _functions;
  final FirebaseStorage _storage;
  final FirebaseFirestore _firestore;

  Stream<String> watchSubmissionStatus(String submissionId) {
    return _firestore.collection('submissions').doc(submissionId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) {
        return 'pending_upload';
      }
      return data['processing_status'] as String? ?? 'pending_upload';
    });
  }

  Future<String> submitReport({
    required String universityId,
    required File image,
    required Position position,
    required DateTime capturedAt,
  }) async {
    final draftCallable = _functions.httpsCallable('createSubmissionDraft');
    final draftResult = await draftCallable.call(<String, dynamic>{
      'universityId': universityId,
    });

    final response = Map<String, dynamic>.from(draftResult.data as Map<dynamic, dynamic>);
    final submissionId = response['submissionId'] as String;
    final uploadPath = response['uploadPath'] as String;

    await _storage.ref(uploadPath).putFile(image);

    final installId = await FirebaseInstallations.instance.getId();

    final finalizeCallable = _functions.httpsCallable('finalizeSubmission');
    await finalizeCallable.call(<String, dynamic>{
      'submissionId': submissionId,
      'lat': position.latitude,
      'lng': position.longitude,
      'horizontalAccuracyM': position.accuracy,
      'capturedAtClient': capturedAt.toUtc().toIso8601String(),
      'installationId': installId,
    });

    return submissionId;
  }
}
