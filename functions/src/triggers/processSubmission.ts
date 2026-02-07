import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { logger } from "firebase-functions";
import { onDocumentWritten } from "firebase-functions/v2/firestore";
import {
  AI_RETRY_BASE_DELAY_MS,
  DEFAULT_UNREADABLE_ARTIST_NAME,
  MAX_AI_RETRIES,
  MIN_TAG_CONFIDENCE
} from "../constants/domain.js";
import { db, storage } from "../firebase.js";
import { analyzeGraffitiImage } from "../services/ai.js";
import { findOrCreateArtist } from "../services/artist.js";
import { createOrUpdateMark } from "../services/mark.js";
import type { AIInstanceResult, Submission } from "../types.js";

function delay(ms: number): Promise<void> {
  return new Promise((resolve) => {
    setTimeout(resolve, ms);
  });
}

async function processSubmissionOnce(submissionId: string, submission: Submission): Promise<void> {
  if (typeof submission.lat !== "number" || typeof submission.lng !== "number") {
    throw new Error("Submission is missing geolocation fields");
  }

  if (!submission.image_storage_path) {
    throw new Error("Submission is missing image_storage_path");
  }

  const aiImageUrl =
    process.env.USE_FAKE_AI === "true"
      ? submission.image_storage_path
      : await (async () => {
          const bucket = storage.bucket();
          const [signedUrl] = await bucket.file(submission.image_storage_path).getSignedUrl({
            action: "read",
            expires: Date.now() + 15 * 60 * 1000
          });
          return signedUrl;
        })();

  const aiOutcome = await analyzeGraffitiImage({
    imageUrl: aiImageUrl,
    submissionId
  });

  if (!aiOutcome.graffitiDetected) {
    await db
      .collection("submissions")
      .doc(submissionId)
      .set(
        {
          processing_status: "processed_rejected_no_graffiti",
          ai_result: {
            graffiti_detected: false,
            instances: [],
            raw_model_metadata: aiOutcome.rawModelMetadata ?? null
          },
          updated_at: FieldValue.serverTimestamp()
        },
        { merge: true }
      );

    logger.info("Submission rejected: no graffiti", {
      submission_id: submissionId,
      university_id: submission.university_id
    });
    return;
  }

  const normalizedInstances = aiOutcome.instances.length > 0 ? aiOutcome.instances : [{ extractedText: null, confidence: 0 }];

  const resolvedInstances: AIInstanceResult[] = [];
  const observedAt = submission.received_at_server ?? Timestamp.now();

  for (const instance of normalizedInstances) {
    const shouldUseExtracted =
      typeof instance.extractedText === "string" &&
      instance.extractedText.trim().length > 0 &&
      instance.confidence >= MIN_TAG_CONFIDENCE;

    const artistName = shouldUseExtracted ? instance.extractedText!.trim() : DEFAULT_UNREADABLE_ARTIST_NAME;

    const { artist, created } = await findOrCreateArtist({
      universityId: submission.university_id,
      artistName
    });

    const { mark } = await createOrUpdateMark({
      universityId: submission.university_id,
      artistId: artist.artist_id,
      lat: submission.lat,
      lng: submission.lng,
      imageStoragePath: submission.image_storage_path,
      observedAt,
      actorUserId: submission.user_id
    });

    resolvedInstances.push({
      extracted_text: instance.extractedText,
      confidence_text: instance.confidence,
      matched_artist_id: created ? null : artist.artist_id,
      created_artist_id: created ? artist.artist_id : null,
      mark_id: mark.mark_id
    });
  }

  await db
    .collection("submissions")
    .doc(submissionId)
    .set(
      {
        processing_status: "processed_accepted",
        ai_result: {
          graffiti_detected: true,
          instances: resolvedInstances,
          raw_model_metadata: aiOutcome.rawModelMetadata ?? null
        },
        updated_at: FieldValue.serverTimestamp()
      },
      { merge: true }
    );

  logger.info("Submission processed", {
    submission_id: submissionId,
    university_id: submission.university_id,
    marks_created_or_updated: resolvedInstances.length
  });
}

export const processSubmission = onDocumentWritten(
  {
    document: "submissions/{submissionId}",
    region: "us-central1",
    retry: false
  },
  async (event) => {
    const submissionId = event.params.submissionId;
    const before = event.data?.before;
    const after = event.data?.after;

    if (!after?.exists) {
      return;
    }

    const beforeStatus = before?.exists ? (before.data() as Submission).processing_status : null;
    const submission = after.data() as Submission;

    if (submission.processing_status !== "pending_processing") {
      return;
    }

    if (beforeStatus === "pending_processing") {
      return;
    }

    let attempt = 0;
    while (attempt < MAX_AI_RETRIES) {
      attempt += 1;
      try {
        await processSubmissionOnce(submissionId, submission);
        return;
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        logger.error("Submission processing attempt failed", {
          submission_id: submissionId,
          university_id: submission.university_id,
          attempt,
          error: message
        });

        await db
          .collection("submissions")
          .doc(submissionId)
          .set(
            {
              retry_count: attempt,
              last_error: message,
              last_attempt_at: FieldValue.serverTimestamp(),
              updated_at: FieldValue.serverTimestamp()
            },
            { merge: true }
          );

        if (attempt >= MAX_AI_RETRIES) {
          await db
            .collection("submissions")
            .doc(submissionId)
            .set(
              {
                processing_status: "failed",
                dead_letter: true,
                updated_at: FieldValue.serverTimestamp()
              },
              { merge: true }
            );
          return;
        }

        await delay(AI_RETRY_BASE_DELAY_MS * 2 ** (attempt - 1));
      }
    }
  }
);
