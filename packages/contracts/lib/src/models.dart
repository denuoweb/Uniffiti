import 'enums.dart';

class University {
  const University({
    required this.universityId,
    required this.displayName,
    required this.allowedEmailDomains,
    required this.mapCenterLat,
    required this.mapCenterLng,
    required this.mapDefaultZoom,
    required this.subscriptionStatus,
    required this.mapVisibility,
  });

  final String universityId;
  final String displayName;
  final List<String> allowedEmailDomains;
  final double mapCenterLat;
  final double mapCenterLng;
  final double mapDefaultZoom;
  final SubscriptionStatus subscriptionStatus;
  final MapVisibility mapVisibility;

  factory University.fromJson(Map<String, dynamic> json) {
    return University(
      universityId: json['university_id'] as String,
      displayName: json['display_name'] as String,
      allowedEmailDomains: (json['allowed_email_domains'] as List<dynamic>).cast<String>(),
      mapCenterLat: (json['map_center_lat'] as num).toDouble(),
      mapCenterLng: (json['map_center_lng'] as num).toDouble(),
      mapDefaultZoom: (json['map_default_zoom'] as num).toDouble(),
      subscriptionStatus: _subscriptionStatusFromWire(json['subscription_status'] as String),
      mapVisibility: _mapVisibilityFromWire(json['map_visibility'] as String? ?? 'public'),
    );
  }

  Map<String, dynamic> toJson() => {
        'university_id': universityId,
        'display_name': displayName,
        'allowed_email_domains': allowedEmailDomains,
        'map_center_lat': mapCenterLat,
        'map_center_lng': mapCenterLng,
        'map_default_zoom': mapDefaultZoom,
        'subscription_status': subscriptionStatus.wire,
        'map_visibility': mapVisibility.wire,
      };
}

class Artist {
  const Artist({
    required this.artistId,
    required this.universityId,
    required this.name,
    required this.nameNormalized,
    required this.colorToken,
  });

  final String artistId;
  final String universityId;
  final String name;
  final String nameNormalized;
  final String colorToken;

  factory Artist.fromJson(Map<String, dynamic> json) => Artist(
        artistId: json['artist_id'] as String,
        universityId: json['university_id'] as String,
        name: json['name'] as String,
        nameNormalized: json['name_normalized'] as String,
        colorToken: json['color_token'] as String,
      );

  Map<String, dynamic> toJson() => {
        'artist_id': artistId,
        'university_id': universityId,
        'name': name,
        'name_normalized': nameNormalized,
        'color_token': colorToken,
      };
}

class Mark {
  const Mark({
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
  final MarkStatus status;
  final String primaryPhotoRef;
  final DateTime? lastSeenAt;

  factory Mark.fromJson(Map<String, dynamic> json) => Mark(
        markId: json['mark_id'] as String,
        universityId: json['university_id'] as String,
        artistId: json['artist_id'] as String,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        status: _markStatusFromWire(json['status'] as String),
        primaryPhotoRef: json['primary_photo_ref'] as String,
        lastSeenAt: _timestampToDateTime(json['last_seen_at']),
      );

  Map<String, dynamic> toJson() => {
        'mark_id': markId,
        'university_id': universityId,
        'artist_id': artistId,
        'lat': lat,
        'lng': lng,
        'status': status.wire,
        'primary_photo_ref': primaryPhotoRef,
        'last_seen_at': lastSeenAt?.toIso8601String(),
      };
}

class SubmissionInstanceResult {
  const SubmissionInstanceResult({
    required this.extractedText,
    required this.confidenceText,
    required this.matchedArtistId,
    required this.createdArtistId,
    required this.markId,
  });

  final String? extractedText;
  final double confidenceText;
  final String? matchedArtistId;
  final String? createdArtistId;
  final String? markId;

  factory SubmissionInstanceResult.fromJson(Map<String, dynamic> json) => SubmissionInstanceResult(
        extractedText: json['extracted_text'] as String?,
        confidenceText: (json['confidence_text'] as num).toDouble(),
        matchedArtistId: json['matched_artist_id'] as String?,
        createdArtistId: json['created_artist_id'] as String?,
        markId: json['mark_id'] as String?,
      );
}

class SubmissionResult {
  const SubmissionResult({
    required this.graffitiDetected,
    required this.instances,
  });

  final bool graffitiDetected;
  final List<SubmissionInstanceResult> instances;

  factory SubmissionResult.fromJson(Map<String, dynamic> json) => SubmissionResult(
        graffitiDetected: json['graffiti_detected'] as bool,
        instances: (json['instances'] as List<dynamic>)
            .map((e) => SubmissionInstanceResult.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Submission {
  const Submission({
    required this.submissionId,
    required this.universityId,
    required this.userId,
    required this.processingStatus,
    required this.imageStoragePath,
  });

  final String submissionId;
  final String universityId;
  final String userId;
  final ProcessingStatus processingStatus;
  final String imageStoragePath;

  factory Submission.fromJson(Map<String, dynamic> json) => Submission(
        submissionId: json['submission_id'] as String,
        universityId: json['university_id'] as String,
        userId: json['user_id'] as String,
        processingStatus: _processingStatusFromWire(json['processing_status'] as String),
        imageStoragePath: json['image_storage_path'] as String,
      );
}

DateTime? _timestampToDateTime(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is DateTime) {
    return value;
  }
  if (value is String) {
    return DateTime.tryParse(value);
  }
  final map = value as Map<String, dynamic>?;
  if (map == null) {
    return null;
  }
  final seconds = map['_seconds'];
  if (seconds is int) {
    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
  }
  return null;
}

SubscriptionStatus _subscriptionStatusFromWire(String value) {
  switch (value) {
    case 'inactive':
      return SubscriptionStatus.inactive;
    case 'trial':
      return SubscriptionStatus.trial;
    case 'active':
      return SubscriptionStatus.active;
    default:
      return SubscriptionStatus.inactive;
  }
}

MarkStatus _markStatusFromWire(String value) {
  switch (value) {
    case 'active':
      return MarkStatus.active;
    case 'removed':
      return MarkStatus.removed;
    case 'expired':
      return MarkStatus.expired;
    default:
      return MarkStatus.active;
  }
}

ProcessingStatus _processingStatusFromWire(String value) {
  switch (value) {
    case 'pending_upload':
      return ProcessingStatus.pendingUpload;
    case 'pending_processing':
      return ProcessingStatus.pendingProcessing;
    case 'processed_accepted':
      return ProcessingStatus.processedAccepted;
    case 'processed_rejected_no_graffiti':
      return ProcessingStatus.processedRejectedNoGraffiti;
    case 'processed_rejected_unclassified':
      return ProcessingStatus.processedRejectedUnclassified;
    case 'failed':
      return ProcessingStatus.failed;
    default:
      return ProcessingStatus.failed;
  }
}

MapVisibility _mapVisibilityFromWire(String value) {
  switch (value) {
    case 'public':
      return MapVisibility.public;
    case 'private':
      return MapVisibility.private;
    default:
      return MapVisibility.public;
  }
}
