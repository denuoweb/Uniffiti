import type { Timestamp } from "firebase-admin/firestore";

export type SubscriptionStatus = "inactive" | "trial" | "active";
export type UserRole = "reporter" | "maintenance" | "admin";
export type MarkStatus = "active" | "removed" | "expired";

export type SubmissionProcessingStatus =
  | "pending_upload"
  | "pending_processing"
  | "processed_accepted"
  | "processed_rejected_no_graffiti"
  | "processed_rejected_unclassified"
  | "failed";

export interface University {
  university_id: string;
  display_name: string;
  allowed_email_domains: string[];
  map_center_lat: number;
  map_center_lng: number;
  map_default_zoom: number;
  subscription_status: SubscriptionStatus;
  map_visibility: "public" | "private";
  created_at?: Timestamp;
  updated_at?: Timestamp;
}

export interface UserProfile {
  user_id: string;
  university_id: string;
  email: string;
  role: UserRole;
  created_at?: Timestamp;
  last_login_at?: Timestamp;
}

export interface Device {
  device_id: string;
  user_id: string;
  university_id: string;
  installation_id: string;
  platform: "android" | "ios";
  app_version?: string;
  registered_at?: Timestamp;
  last_seen_at?: Timestamp;
}

export interface Artist {
  artist_id: string;
  university_id: string;
  name: string;
  name_normalized: string;
  color_token: string;
  created_at?: Timestamp;
  updated_at?: Timestamp;
}

export interface Mark {
  mark_id: string;
  university_id: string;
  artist_id: string;
  lat: number;
  lng: number;
  first_seen_at?: Timestamp;
  last_seen_at?: Timestamp;
  status: MarkStatus;
  primary_photo_ref: string;
  evidence_refs: string[];
  removed_at?: Timestamp | null;
  removed_by_user_id?: string | null;
  created_at?: Timestamp;
  updated_at?: Timestamp;
}

export interface AIInstanceResult {
  extracted_text: string | null;
  confidence_text: number;
  matched_artist_id: string | null;
  created_artist_id: string | null;
  mark_id: string | null;
}

export interface AIResult {
  graffiti_detected: boolean;
  instances: AIInstanceResult[];
  raw_model_metadata?: Record<string, unknown>;
}

export interface Submission {
  submission_id: string;
  university_id: string;
  user_id: string;
  device_installation_id?: string;
  captured_at_client?: Timestamp | null;
  received_at_server?: Timestamp;
  lat?: number;
  lng?: number;
  horizontal_accuracy_m?: number;
  image_storage_path: string;
  processing_status: SubmissionProcessingStatus;
  ai_result?: AIResult;
  retry_count?: number;
  last_error?: string;
  dead_letter?: boolean;
  image_deleted_at?: Timestamp | null;
  created_at?: Timestamp;
  updated_at?: Timestamp;
}

export interface AuditLog {
  audit_id: string;
  university_id: string;
  actor_user_id: string;
  action_type: "remove" | "restore" | "rename" | "merge" | "reassign";
  entity_type: "mark" | "artist";
  entity_id: string;
  timestamp?: Timestamp;
  details?: Record<string, unknown>;
}

export interface ExtractedTagInstance {
  extractedText: string | null;
  confidence: number;
}

export interface AnalyzedGraffiti {
  graffitiDetected: boolean;
  instances: ExtractedTagInstance[];
  rawModelMetadata?: Record<string, unknown>;
}
