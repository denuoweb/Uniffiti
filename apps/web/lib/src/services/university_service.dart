import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uniffiti_contracts/contracts.dart';

class UniversityService {
  UniversityService({FirebaseFirestore? firestore}) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<University>> streamUniversities() {
    return _firestore.collection('universities').orderBy('display_name').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return University.fromJson({
          ...data,
          'university_id': data['university_id'] ?? doc.id,
          'map_visibility': data['map_visibility'] ?? 'public',
        });
      }).toList(growable: false);
    });
  }

  Future<University> getUniversity(String universityId) async {
    final doc = await _firestore.collection('universities').doc(universityId).get();
    final data = doc.data();
    if (data == null) {
      throw StateError('University not found: $universityId');
    }
    return University.fromJson({
      ...data,
      'university_id': data['university_id'] ?? doc.id,
      'map_visibility': data['map_visibility'] ?? 'public',
    });
  }
}
