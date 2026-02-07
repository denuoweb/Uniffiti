import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ArtistView {
  const ArtistView({
    required this.artistId,
    required this.name,
    required this.colorToken,
  });

  final String artistId;
  final String name;
  final String colorToken;
}

class MarkView {
  const MarkView({
    required this.markId,
    required this.universityId,
    required this.artistId,
    required this.lat,
    required this.lng,
    required this.status,
    required this.primaryPhotoRef,
    required this.lastSeenAt,
  });

  final String markId;
  final String universityId;
  final String artistId;
  final double lat;
  final double lng;
  final String status;
  final String primaryPhotoRef;
  final DateTime? lastSeenAt;
}

class MapService {
  MapService({FirebaseFirestore? firestore, FirebaseStorage? storage})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  Stream<List<ArtistView>> streamArtists(String universityId) {
    return _firestore
        .collection('artists')
        .where('university_id', isEqualTo: universityId)
        .orderBy('name_normalized')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return ArtistView(
          artistId: data['artist_id'] as String? ?? doc.id,
          name: data['name'] as String? ?? 'UNKNOWN',
          colorToken: data['color_token'] as String? ?? 'hsl(0,70%,45%)',
        );
      }).toList(growable: false);
    });
  }

  Stream<List<MarkView>> streamMarks({
    required String universityId,
    String? artistId,
    bool includeRemoved = false,
  }) {
    Query<Map<String, dynamic>> query = _firestore
        .collection('marks')
        .where('university_id', isEqualTo: universityId);

    if (includeRemoved) {
      query = query.where('status', whereIn: const ['active', 'removed']);
    } else {
      query = query.where('status', isEqualTo: 'active');
    }

    if (artistId != null && artistId.isNotEmpty) {
      query = query.where('artist_id', isEqualTo: artistId);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return MarkView(
          markId: data['mark_id'] as String? ?? doc.id,
          universityId: data['university_id'] as String,
          artistId: data['artist_id'] as String,
          lat: (data['lat'] as num).toDouble(),
          lng: (data['lng'] as num).toDouble(),
          status: data['status'] as String? ?? 'active',
          primaryPhotoRef: data['primary_photo_ref'] as String? ?? '',
          lastSeenAt: _asDateTime(data['last_seen_at']),
        );
      }).toList(growable: false);
    });
  }

  Future<String?> resolvePhotoUrl(String ref) async {
    if (ref.isEmpty) {
      return null;
    }
    if (ref.startsWith('http://') || ref.startsWith('https://')) {
      return ref;
    }
    try {
      return await _storage.ref(ref).getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  DateTime? _asDateTime(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }
}
