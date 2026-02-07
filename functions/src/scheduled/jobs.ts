import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { logger } from "firebase-functions";
import { onSchedule } from "firebase-functions/v2/scheduler";
import {
  MARK_EXPIRATION_DAYS,
  REJECTED_IMAGE_RETENTION_HOURS
} from "../constants/domain.js";
import { db, storage } from "../firebase.js";
import type { Mark, Submission } from "../types.js";

const DAY_MS = 24 * 60 * 60 * 1000;
const HOUR_MS = 60 * 60 * 1000;

async function expireBatch(cutoff: Timestamp): Promise<number> {
  const snap = await db
    .collection("marks")
    .where("last_seen_at", "<=", cutoff)
    .limit(500)
    .get();

  if (snap.empty) {
    return 0;
  }

  const batch = db.batch();
  let changed = 0;

  for (const doc of snap.docs) {
    const mark = doc.data() as Mark;
    if (mark.status === "expired") {
      continue;
    }

    changed += 1;
    batch.set(
      doc.ref,
      {
        status: "expired",
        updated_at: FieldValue.serverTimestamp()
      },
      { merge: true }
    );
  }

  if (changed > 0) {
    await batch.commit();
  }

  return changed;
}

async function purgeRejectedImageBatch(cutoff: Timestamp): Promise<number> {
  const snap = await db
    .collection("submissions")
    .where("processing_status", "in", ["processed_rejected_no_graffiti", "processed_rejected_unclassified"])
    .where("received_at_server", "<=", cutoff)
    .limit(200)
    .get();

  if (snap.empty) {
    return 0;
  }

  let changed = 0;

  for (const doc of snap.docs) {
    const submission = doc.data() as Submission;
    if (!submission.image_storage_path || submission.image_deleted_at) {
      continue;
    }

    try {
      await storage.bucket().file(submission.image_storage_path).delete({ ignoreNotFound: true });
      await doc.ref.set(
        {
          image_deleted_at: FieldValue.serverTimestamp(),
          updated_at: FieldValue.serverTimestamp()
        },
        { merge: true }
      );
      changed += 1;
    } catch (error) {
      logger.error("Rejected image deletion failed", {
        submission_id: submission.submission_id,
        error: error instanceof Error ? error.message : String(error)
      });
    }
  }

  return changed;
}

export const expireOldMarks = onSchedule(
  {
    schedule: "every day 02:15",
    region: "us-central1",
    timeZone: "UTC"
  },
  async () => {
    const cutoff = Timestamp.fromMillis(Date.now() - MARK_EXPIRATION_DAYS * DAY_MS);

    let total = 0;
    while (true) {
      const changed = await expireBatch(cutoff);
      total += changed;
      if (changed === 0) {
        break;
      }
    }

    logger.info("expireOldMarks completed", {
      expired_count: total,
      cutoff: cutoff.toDate().toISOString()
    });
  }
);

export const purgeRejectedSubmissionImages = onSchedule(
  {
    schedule: "every day 03:00",
    region: "us-central1",
    timeZone: "UTC"
  },
  async () => {
    const cutoff = Timestamp.fromMillis(Date.now() - REJECTED_IMAGE_RETENTION_HOURS * HOUR_MS);

    let total = 0;
    while (true) {
      const changed = await purgeRejectedImageBatch(cutoff);
      total += changed;
      if (changed === 0) {
        break;
      }
    }

    logger.info("purgeRejectedSubmissionImages completed", {
      deleted_count: total,
      cutoff: cutoff.toDate().toISOString()
    });
  }
);
