import { afterAll, beforeAll, describe, expect, test } from "vitest";
import { initializeApp, deleteApp, getApps } from "firebase-admin/app";
import { Firestore, Timestamp, getFirestore } from "firebase-admin/firestore";

const hasFirestoreEmulator = Boolean(process.env.FIRESTORE_EMULATOR_HOST);
const hasFunctionsEmulator = Boolean(process.env.CLOUD_EVENTARC_EMULATOR_HOST);
const shouldSkip = !hasFirestoreEmulator || !hasFunctionsEmulator;

async function waitForTerminalStatus(
  db: Firestore,
  submissionId: string,
  timeoutMs = 30000
): Promise<{ status: string; data: Record<string, unknown> }> {
  const start = Date.now();

  while (Date.now() - start < timeoutMs) {
    const doc = await db.collection("submissions").doc(submissionId).get();
    const data = doc.data() as Record<string, unknown> | undefined;
    if (data) {
      const status = String(data.processing_status ?? "");
      if (status !== "pending_processing") {
        return { status, data };
      }
    }

    await new Promise((resolve) => {
      setTimeout(resolve, 250);
    });
  }

  throw new Error(`Submission ${submissionId} did not reach terminal status before timeout`);
}

async function createSubmissionFixture(params: {
  db: Firestore;
  submissionId: string;
  universityId: string;
  userId: string;
  imageFixturePath: string;
  lat: number;
  lng: number;
}): Promise<void> {
  await params.db.collection("submissions").doc(params.submissionId).set({
    submission_id: params.submissionId,
    university_id: params.universityId,
    user_id: params.userId,
    image_storage_path: params.imageFixturePath,
    lat: params.lat,
    lng: params.lng,
    horizontal_accuracy_m: 1.8,
    received_at_server: Timestamp.now(),
    processing_status: "pending_processing",
    created_at: Timestamp.now(),
    updated_at: Timestamp.now()
  });
}

describe.skipIf(shouldSkip)("processSubmission trigger integration", () => {
  let db: Firestore;

  beforeAll(() => {
    const existing = getApps();
    if (existing.length === 0) {
      initializeApp({
        projectId: process.env.GCLOUD_PROJECT ?? "uniffiti-dev"
      });
    }
    db = getFirestore();
  });

  afterAll(async () => {
    await Promise.all(getApps().map((app) => deleteApp(app)));
  });

  test("rejects no-graffiti fixture and creates no marks", async () => {
    const suffix = Date.now().toString(36);
    const universityId = `it-no-graffiti-${suffix}`;
    const submissionId = `sub-no-graffiti-${suffix}`;

    await createSubmissionFixture({
      db,
      submissionId,
      universityId,
      userId: `user-${suffix}`,
      imageFixturePath: `fixtures/no-graffiti-${suffix}.jpg`,
      lat: 37.1,
      lng: -122.1
    });

    const result = await waitForTerminalStatus(db, submissionId);
    expect(result.status).toBe("processed_rejected_no_graffiti");

    const marks = await db.collection("marks").where("university_id", "==", universityId).get();
    expect(marks.size).toBe(0);
  });

  test("processes multi fixture into readable + UNREADABLE artists and marks", async () => {
    const suffix = Date.now().toString(36);
    const universityId = `it-multi-${suffix}`;
    const submissionId = `sub-multi-${suffix}`;

    await createSubmissionFixture({
      db,
      submissionId,
      universityId,
      userId: `user-${suffix}`,
      imageFixturePath: `fixtures/multi-${suffix}.jpg`,
      lat: 36.5,
      lng: -121.9
    });

    const result = await waitForTerminalStatus(db, submissionId);
    expect(result.status).toBe("processed_accepted");

    const aiResult = result.data.ai_result as Record<string, unknown>;
    expect(aiResult).toBeTruthy();
    expect(aiResult.graffiti_detected).toBe(true);

    const instances = aiResult.instances as Array<Record<string, unknown>>;
    expect(instances.length).toBe(2);

    const artists = await db.collection("artists").where("university_id", "==", universityId).get();
    const names = artists.docs.map((doc) => String(doc.data().name_normalized)).sort();
    expect(names).toEqual(["AXLE", "UNREADABLE"]);

    const marks = await db
      .collection("marks")
      .where("university_id", "==", universityId)
      .where("status", "==", "active")
      .get();
    expect(marks.size).toBe(2);
  });

  test("updates existing mark within proximity for same readable artist", async () => {
    const suffix = Date.now().toString(36);
    const universityId = `it-proximity-${suffix}`;
    const userId = `user-${suffix}`;

    const firstSubmissionId = `sub-proximity-a-${suffix}`;
    await createSubmissionFixture({
      db,
      submissionId: firstSubmissionId,
      universityId,
      userId,
      imageFixturePath: `fixtures/readable-axle-first-${suffix}.jpg`,
      lat: 40.001,
      lng: -73.002
    });

    const firstResult = await waitForTerminalStatus(db, firstSubmissionId);
    expect(firstResult.status).toBe("processed_accepted");

    const secondSubmissionId = `sub-proximity-b-${suffix}`;
    await createSubmissionFixture({
      db,
      submissionId: secondSubmissionId,
      universityId,
      userId,
      imageFixturePath: `fixtures/readable-axle-second-${suffix}.jpg`,
      lat: 40.00101,
      lng: -73.002
    });

    const secondResult = await waitForTerminalStatus(db, secondSubmissionId);
    expect(secondResult.status).toBe("processed_accepted");

    const axleArtist = await db
      .collection("artists")
      .where("university_id", "==", universityId)
      .where("name_normalized", "==", "AXLE")
      .limit(1)
      .get();

    expect(axleArtist.empty).toBe(false);
    const artistId = String(axleArtist.docs[0].data().artist_id);

    const marks = await db
      .collection("marks")
      .where("university_id", "==", universityId)
      .where("artist_id", "==", artistId)
      .where("status", "==", "active")
      .get();

    expect(marks.size).toBe(1);

    const markData = marks.docs[0].data() as Record<string, unknown>;
    expect(markData.primary_photo_ref).toContain("readable-axle-second");

    const evidenceRefs = (markData.evidence_refs as string[]) ?? [];
    expect(evidenceRefs.length).toBeGreaterThanOrEqual(2);
  });
});
