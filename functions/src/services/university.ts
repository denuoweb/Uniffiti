import type { University, SubscriptionStatus } from "../types.js";
import { db } from "../firebase.js";
import { extractEmailDomain } from "../utils/normalize.js";
import { failedPrecondition, notFound, permissionDenied } from "../utils/errors.js";

export async function resolveUniversityFromEmail(email: string): Promise<University[]> {
  const domain = extractEmailDomain(email);
  const snap = await db
    .collection("universities")
    .where("allowed_email_domains", "array-contains", domain)
    .get();

  return snap.docs.map((doc) => doc.data() as University);
}

export async function resolveUniversityForEmailOrThrow(params: {
  email: string;
  selectedUniversityId?: string;
}): Promise<University> {
  const matched = await resolveUniversityFromEmail(params.email);

  if (matched.length === 0) {
    permissionDenied("Email domain is not eligible for any configured university");
  }

  if (params.selectedUniversityId) {
    const selected = matched.find((u) => u.university_id === params.selectedUniversityId);
    if (!selected) {
      failedPrecondition("Selected university does not match email domain");
    }
    return selected;
  }

  if (matched.length > 1) {
    failedPrecondition("Email domain matches multiple universities; selection required");
  }

  return matched[0];
}

export async function getUniversityOrThrow(universityId: string): Promise<University> {
  const doc = await db.collection("universities").doc(universityId).get();
  if (!doc.exists) {
    notFound("University not found");
  }
  return doc.data() as University;
}

export function isSubscriptionActiveForMaintenance(status: SubscriptionStatus): boolean {
  return status === "active" || status === "trial";
}
