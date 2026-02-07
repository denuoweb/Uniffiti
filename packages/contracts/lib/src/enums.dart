enum SubscriptionStatus { inactive, trial, active }

enum UserRole { reporter, maintenance, admin }

enum MarkStatus { active, removed, expired }

enum ProcessingStatus {
  pendingUpload,
  pendingProcessing,
  processedAccepted,
  processedRejectedNoGraffiti,
  processedRejectedUnclassified,
  failed,
}

enum MapVisibility { public, private }

extension SubscriptionStatusWire on SubscriptionStatus {
  String get wire {
    switch (this) {
      case SubscriptionStatus.inactive:
        return 'inactive';
      case SubscriptionStatus.trial:
        return 'trial';
      case SubscriptionStatus.active:
        return 'active';
    }
  }
}

extension UserRoleWire on UserRole {
  String get wire {
    switch (this) {
      case UserRole.reporter:
        return 'reporter';
      case UserRole.maintenance:
        return 'maintenance';
      case UserRole.admin:
        return 'admin';
    }
  }
}

extension MarkStatusWire on MarkStatus {
  String get wire {
    switch (this) {
      case MarkStatus.active:
        return 'active';
      case MarkStatus.removed:
        return 'removed';
      case MarkStatus.expired:
        return 'expired';
    }
  }
}

extension ProcessingStatusWire on ProcessingStatus {
  String get wire {
    switch (this) {
      case ProcessingStatus.pendingUpload:
        return 'pending_upload';
      case ProcessingStatus.pendingProcessing:
        return 'pending_processing';
      case ProcessingStatus.processedAccepted:
        return 'processed_accepted';
      case ProcessingStatus.processedRejectedNoGraffiti:
        return 'processed_rejected_no_graffiti';
      case ProcessingStatus.processedRejectedUnclassified:
        return 'processed_rejected_unclassified';
      case ProcessingStatus.failed:
        return 'failed';
    }
  }
}

extension MapVisibilityWire on MapVisibility {
  String get wire {
    switch (this) {
      case MapVisibility.public:
        return 'public';
      case MapVisibility.private:
        return 'private';
    }
  }
}
