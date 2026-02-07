import { FieldValue } from "firebase-admin/firestore";
import type { Artist } from "../types.js";
import { db } from "../firebase.js";
import { normalizeArtistName, deterministicColorToken } from "../utils/normalize.js";

export async function findArtistByNormalizedName(params: {
  universityId: string;
  nameNormalized: string;
}): Promise<Artist | null> {
  const snap = await db
    .collection("artists")
    .where("university_id", "==", params.universityId)
    .where("name_normalized", "==", params.nameNormalized)
    .limit(1)
    .get();

  if (snap.empty) {
    return null;
  }

  return snap.docs[0].data() as Artist;
}

export async function findOrCreateArtist(params: {
  universityId: string;
  artistName: string;
}): Promise<{ artist: Artist; created: boolean }> {
  const nameNormalized = normalizeArtistName(params.artistName);
  const existing = await findArtistByNormalizedName({
    universityId: params.universityId,
    nameNormalized
  });

  if (existing) {
    return { artist: existing, created: false };
  }

  const ref = db.collection("artists").doc();
  const artist: Artist = {
    artist_id: ref.id,
    university_id: params.universityId,
    name: params.artistName,
    name_normalized: nameNormalized,
    color_token: deterministicColorToken(nameNormalized)
  };

  await ref.set({
    ...artist,
    created_at: FieldValue.serverTimestamp(),
    updated_at: FieldValue.serverTimestamp()
  });

  return { artist, created: true };
}
