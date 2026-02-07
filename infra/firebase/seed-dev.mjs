#!/usr/bin/env node
import { initializeApp } from "firebase-admin/app";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { getAuth } from "firebase-admin/auth";

const projectId = process.env.GCLOUD_PROJECT || "uniffiti-dev";
initializeApp({ projectId });

const db = getFirestore();
const auth = getAuth();

const demoUniversity = {
  university_id: "demo-u",
  display_name: "Demo University",
  allowed_email_domains: ["demo.edu"],
  map_center_lat: 37.7749,
  map_center_lng: -122.4194,
  map_default_zoom: 15,
  subscription_status: "active",
  map_visibility: "public",
  created_at: FieldValue.serverTimestamp(),
  updated_at: FieldValue.serverTimestamp()
};

async function main() {
  await db.collection("universities").doc(demoUniversity.university_id).set(demoUniversity, { merge: true });

  const maintenanceUid = "seed-maintenance-user";
  try {
    await auth.getUser(maintenanceUid);
  } catch {
    await auth.createUser({
      uid: maintenanceUid,
      email: "maintenance@demo.edu",
      emailVerified: true
    });
  }

  await db.collection("users").doc(maintenanceUid).set(
    {
      user_id: maintenanceUid,
      university_id: demoUniversity.university_id,
      email: "maintenance@demo.edu",
      role: "maintenance",
      created_at: FieldValue.serverTimestamp(),
      last_login_at: FieldValue.serverTimestamp()
    },
    { merge: true }
  );

  console.log("Seed complete for project", projectId);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
