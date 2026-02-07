import { FieldValue, Timestamp } from "firebase-admin/firestore";
import type { Mark } from "../types.js";
import { db } from "../firebase.js";
import { MARK_PROXIMITY_THRESHOLD_METERS } from "../constants/domain.js";
import { haversineDistanceMeters } from "../utils/geo.js";

export async function findMatchingActiveMark(params: {
  universityId: string;
  artistId: string;
  lat: number;
  lng: number;
}): Promise<Mark | null> {
  const snap = await db
    .collection("marks")
    .where("university_id", "==", params.universityId)
    .where("artist_id", "==", params.artistId)
    .where("status", "==", "active")
    .limit(150)
    .get();

  let nearest: Mark | null = null;
  let nearestDistance = Number.MAX_SAFE_INTEGER;

  for (const doc of snap.docs) {
    const mark = doc.data() as Mark;
    const distance = haversineDistanceMeters(params.lat, params.lng, mark.lat, mark.lng);
    if (distance <= MARK_PROXIMITY_THRESHOLD_METERS && distance < nearestDistance) {
      nearest = mark;
      nearestDistance = distance;
    }
  }

  return nearest;
}

export async function createOrUpdateMark(params: {
  universityId: string;
  artistId: string;
  lat: number;
  lng: number;
  imageStoragePath: string;
  observedAt: Timestamp;
  actorUserId: string;
}): Promise<{ mark: Mark; created: boolean }> {
  const existing = await findMatchingActiveMark({
    universityId: params.universityId,
    artistId: params.artistId,
    lat: params.lat,
    lng: params.lng
  });

  if (existing) {
    const ref = db.collection("marks").doc(existing.mark_id);
    const evidenceRefs = Array.from(new Set([...(existing.evidence_refs ?? []), params.imageStoragePath]));
    await ref.set(
      {
        lat: params.lat,
        lng: params.lng,
        last_seen_at: params.observedAt,
        primary_photo_ref: params.imageStoragePath,
        evidence_refs: evidenceRefs,
        removed_at: null,
        removed_by_user_id: null,
        status: "active",
        updated_at: FieldValue.serverTimestamp(),
        updated_by_user_id: params.actorUserId
      },
      { merge: true }
    );

    return {
      mark: {
        ...existing,
        lat: params.lat,
        lng: params.lng,
        status: "active",
        primary_photo_ref: params.imageStoragePath,
        evidence_refs: evidenceRefs,
        removed_at: null,
        removed_by_user_id: null
      },
      created: false
    };
  }

  const ref = db.collection("marks").doc();
  const mark: Mark = {
    mark_id: ref.id,
    university_id: params.universityId,
    artist_id: params.artistId,
    lat: params.lat,
    lng: params.lng,
    status: "active",
    primary_photo_ref: params.imageStoragePath,
    evidence_refs: [params.imageStoragePath],
    removed_at: null,
    removed_by_user_id: null
  };

  await ref.set({
    ...mark,
    first_seen_at: params.observedAt,
    last_seen_at: params.observedAt,
    created_at: FieldValue.serverTimestamp(),
    updated_at: FieldValue.serverTimestamp(),
    created_by_user_id: params.actorUserId
  });

  return { mark, created: true };
}
