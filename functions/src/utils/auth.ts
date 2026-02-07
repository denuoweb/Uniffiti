import { FieldValue } from "firebase-admin/firestore";
import { CallableRequest } from "firebase-functions/v2/https";
import type { UserProfile, UserRole } from "../types.js";
import { db } from "../firebase.js";
import { permissionDenied, failedPrecondition, notFound } from "./errors.js";

export function requireAuth<T>(request: CallableRequest<T>): string {
  const uid = request.auth?.uid;
  if (!uid) {
    permissionDenied("Authentication required");
  }
  return uid;
}

export async function getUserProfileOrThrow(uid: string): Promise<UserProfile> {
  const doc = await db.collection("users").doc(uid).get();
  if (!doc.exists) {
    notFound("User profile not found");
  }
  return doc.data() as UserProfile;
}

export async function upsertUserProfile(params: {
  uid: string;
  universityId: string;
  email: string;
  role?: UserRole;
}): Promise<UserProfile> {
  const ref = db.collection("users").doc(params.uid);
  const current = await ref.get();

  if (!current.exists) {
    const profile: UserProfile = {
      user_id: params.uid,
      university_id: params.universityId,
      email: params.email,
      role: params.role ?? "reporter"
    };
    await ref.set({
      ...profile,
      created_at: FieldValue.serverTimestamp(),
      last_login_at: FieldValue.serverTimestamp()
    });
    return profile;
  }

  const existing = current.data() as UserProfile;
  if (existing.university_id !== params.universityId) {
    failedPrecondition("User already belongs to a different university");
  }

  await ref.set(
    {
      email: params.email,
      last_login_at: FieldValue.serverTimestamp(),
      updated_at: FieldValue.serverTimestamp()
    },
    { merge: true }
  );

  return existing;
}

export function requireRole(user: UserProfile, allowedRoles: UserRole[]): void {
  if (!allowedRoles.includes(user.role)) {
    permissionDenied("Insufficient role for this operation");
  }
}

export function requireTenant(user: UserProfile, universityId: string): void {
  if (user.university_id !== universityId) {
    permissionDenied("Cross-tenant access denied");
  }
}

export function requirePlatformAdmin(request: CallableRequest<unknown>): void {
  if (request.auth?.token.platform_admin !== true) {
    permissionDenied("Platform admin permissions required");
  }
}
