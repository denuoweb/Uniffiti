import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { onCall } from "firebase-functions/v2/https";
import { z } from "zod";
import { auth, db } from "./firebase.js";
import {
  GPS_THRESHOLD_METERS,
  DEFAULT_UNREADABLE_ARTIST_NAME
} from "./constants/domain.js";
import {
  requireAuth,
  getUserProfileOrThrow,
  upsertUserProfile,
  requireRole,
  requireTenant,
  requirePlatformAdmin
} from "./utils/auth.js";
import {
  invalidArgument,
  failedPrecondition,
  notFound,
  permissionDenied
} from "./utils/errors.js";
import {
  getUniversityOrThrow,
  isSubscriptionActiveForMaintenance,
  resolveUniversityForEmailOrThrow
} from "./services/university.js";
import { isAllowedMarkStatusTransition } from "./utils/transitions.js";
import type { Mark, Submission, SubscriptionStatus } from "./types.js";

const registerDeviceSchema = z.object({
  emailDomainResolvedUniversityId: z.string().min(1),
  installationId: z.string().min(8),
  platform: z.enum(["android", "ios"]),
  appVersion: z.string().min(1).optional()
});

const createSubmissionDraftSchema = z.object({
  universityId: z.string().min(1)
});

const finalizeSubmissionSchema = z.object({
  submissionId: z.string().min(1),
  lat: z.number().gte(-90).lte(90),
  lng: z.number().gte(-180).lte(180),
  horizontalAccuracyM: z.number().positive(),
  capturedAtClient: z.string().datetime(),
  installationId: z.string().min(8)
});

const setMarkStatusSchema = z.object({
  markId: z.string().min(1),
  targetStatus: z.enum(["active", "removed"])
});

const adminSetSubscriptionSchema = z.object({
  universityId: z.string().min(1),
  subscriptionStatus: z.enum(["inactive", "trial", "active"])
});

export const registerDevice = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = registerDeviceSchema.parse(request.data);

  const authUser = await auth.getUser(uid);
  const email = authUser.email;
  if (!email) {
    failedPrecondition("Authenticated user does not have an email address");
  }

  const university = await resolveUniversityForEmailOrThrow({
    email,
    selectedUniversityId: data.emailDomainResolvedUniversityId
  });

  const profile = await upsertUserProfile({
    uid,
    universityId: university.university_id,
    email
  });

  const deviceId = `${uid}_${data.installationId}`;
  await db
    .collection("devices")
    .doc(deviceId)
    .set(
      {
        device_id: deviceId,
        user_id: uid,
        university_id: university.university_id,
        installation_id: data.installationId,
        platform: data.platform,
        app_version: data.appVersion ?? null,
        registered_at: FieldValue.serverTimestamp(),
        last_seen_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp()
      },
      { merge: true }
    );

  return {
    deviceId,
    universityId: university.university_id,
    role: profile.role
  };
});

export const createSubmissionDraft = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = createSubmissionDraftSchema.parse(request.data);

  const user = await getUserProfileOrThrow(uid);
  requireTenant(user, data.universityId);

  const ref = db.collection("submissions").doc();
  const submission: Submission = {
    submission_id: ref.id,
    university_id: data.universityId,
    user_id: uid,
    image_storage_path: `universities/${data.universityId}/submissions/${ref.id}/original.jpg`,
    processing_status: "pending_upload"
  };

  await ref.set({
    ...submission,
    created_at: FieldValue.serverTimestamp(),
    updated_at: FieldValue.serverTimestamp()
  });

  return {
    submissionId: ref.id,
    uploadPath: submission.image_storage_path
  };
});

export const finalizeSubmission = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = finalizeSubmissionSchema.parse(request.data);

  if (data.horizontalAccuracyM > GPS_THRESHOLD_METERS) {
    failedPrecondition(`Submission rejected: horizontal accuracy exceeds ${GPS_THRESHOLD_METERS} meters`);
  }

  const user = await getUserProfileOrThrow(uid);
  const submissionRef = db.collection("submissions").doc(data.submissionId);
  const submissionSnap = await submissionRef.get();

  if (!submissionSnap.exists) {
    notFound("Submission draft not found");
  }

  const submission = submissionSnap.data() as Submission;
  if (submission.user_id !== uid) {
    permissionDenied("Cannot finalize another user's submission");
  }

  requireTenant(user, submission.university_id);

  const deviceRef = db.collection("devices").doc(`${uid}_${data.installationId}`);
  const deviceSnap = await deviceRef.get();
  if (!deviceSnap.exists) {
    failedPrecondition("Device is not registered. Re-verify and register this installation.");
  }

  const deviceUniversity = deviceSnap.data()?.university_id;
  if (deviceUniversity !== submission.university_id) {
    permissionDenied("Device registration tenant mismatch");
  }

  await submissionRef.set(
    {
      device_installation_id: data.installationId,
      lat: data.lat,
      lng: data.lng,
      horizontal_accuracy_m: data.horizontalAccuracyM,
      captured_at_client: Timestamp.fromDate(new Date(data.capturedAtClient)),
      received_at_server: FieldValue.serverTimestamp(),
      processing_status: "pending_processing",
      retry_count: 0,
      dead_letter: false,
      updated_at: FieldValue.serverTimestamp()
    },
    { merge: true }
  );

  await deviceRef.set(
    {
      last_seen_at: FieldValue.serverTimestamp(),
      updated_at: FieldValue.serverTimestamp()
    },
    { merge: true }
  );

  return {
    processingStatus: "pending_processing"
  };
});

export const setMarkStatus = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = setMarkStatusSchema.parse(request.data);

  const user = await getUserProfileOrThrow(uid);
  requireRole(user, ["maintenance", "admin"]);

  const markRef = db.collection("marks").doc(data.markId);
  const markSnap = await markRef.get();
  if (!markSnap.exists) {
    notFound("Mark not found");
  }

  const mark = markSnap.data() as Mark;
  requireTenant(user, mark.university_id);

  if (mark.status === "expired") {
    failedPrecondition("Expired marks cannot be changed");
  }

  if (mark.status === data.targetStatus) {
    return {
      markId: mark.mark_id,
      status: mark.status,
      updatedAt: new Date().toISOString()
    };
  }

  if (!isAllowedMarkStatusTransition(mark.status, data.targetStatus)) {
    invalidArgument("Only active <-> removed transitions are allowed");
  }

  const university = await getUniversityOrThrow(mark.university_id);
  if (!isSubscriptionActiveForMaintenance(university.subscription_status)) {
    failedPrecondition("Maintenance actions are disabled because subscription is inactive");
  }

  const mutation =
    data.targetStatus === "removed"
      ? {
          status: "removed",
          removed_at: FieldValue.serverTimestamp(),
          removed_by_user_id: uid,
          updated_at: FieldValue.serverTimestamp()
        }
      : {
          status: "active",
          removed_at: null,
          removed_by_user_id: null,
          updated_at: FieldValue.serverTimestamp()
        };

  await markRef.set(mutation, { merge: true });

  const auditRef = db.collection("audit_logs").doc();
  await auditRef.set({
    audit_id: auditRef.id,
    university_id: mark.university_id,
    actor_user_id: uid,
    action_type: data.targetStatus === "removed" ? "remove" : "restore",
    entity_type: "mark",
    entity_id: mark.mark_id,
    timestamp: FieldValue.serverTimestamp(),
    details: {
      from_status: mark.status,
      to_status: data.targetStatus
    }
  });

  return {
    markId: mark.mark_id,
    status: data.targetStatus,
    updatedAt: new Date().toISOString()
  };
});

export const adminSetUniversitySubscription = onCall(async (request) => {
  requireAuth(request);
  requirePlatformAdmin(request);

  const data = adminSetSubscriptionSchema.parse(request.data);
  const university = await getUniversityOrThrow(data.universityId);

  await db
    .collection("universities")
    .doc(university.university_id)
    .set(
      {
        subscription_status: data.subscriptionStatus,
        updated_at: FieldValue.serverTimestamp()
      },
      { merge: true }
    );

  return {
    universityId: university.university_id,
    subscriptionStatus: data.subscriptionStatus as SubscriptionStatus
  };
});

export const constants = {
  DEFAULT_UNREADABLE_ARTIST_NAME
};
