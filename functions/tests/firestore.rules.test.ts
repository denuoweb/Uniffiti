import fs from "node:fs/promises";
import path from "node:path";
import { beforeAll, afterAll, describe, test, expect } from "vitest";
import {
  initializeTestEnvironment,
  RulesTestEnvironment,
  assertFails,
  assertSucceeds
} from "@firebase/rules-unit-testing";

const host = process.env.FIRESTORE_EMULATOR_HOST;
const shouldSkip = !host;
const __dirname = path.dirname(new URL(import.meta.url).pathname);

describe.skipIf(shouldSkip)("firestore security rules", () => {
  let testEnv: RulesTestEnvironment;

  beforeAll(async () => {
    const rulesPath = path.resolve(__dirname, "../../infra/firebase/firestore.rules");
    const rules = await fs.readFile(rulesPath, "utf8");

    testEnv = await initializeTestEnvironment({
      projectId: "uniffiti-dev",
      firestore: {
        rules,
        host: "127.0.0.1",
        port: 8080
      }
    });

    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await db.collection("universities").doc("public-u").set({
        university_id: "public-u",
        map_visibility: "public",
        subscription_status: "active"
      });

      await db.collection("universities").doc("private-u").set({
        university_id: "private-u",
        map_visibility: "private",
        subscription_status: "active"
      });

      await db.collection("users").doc("u1").set({
        user_id: "u1",
        university_id: "public-u",
        role: "reporter",
        email: "u1@demo.edu"
      });

      await db.collection("marks").doc("m1").set({
        mark_id: "m1",
        university_id: "public-u",
        artist_id: "a1",
        status: "active"
      });

      await db.collection("marks").doc("m2").set({
        mark_id: "m2",
        university_id: "private-u",
        artist_id: "a2",
        status: "active"
      });
    });
  });

  afterAll(async () => {
    await testEnv.cleanup();
  });

  test("unauthenticated users can read marks for public universities", async () => {
    const db = testEnv.unauthenticatedContext().firestore();
    await assertSucceeds(db.collection("marks").doc("m1").get());
  });

  test("unauthenticated users cannot read marks for private universities", async () => {
    const db = testEnv.unauthenticatedContext().firestore();
    await assertFails(db.collection("marks").doc("m2").get());
  });

  test("users cannot write marks directly", async () => {
    const db = testEnv.authenticatedContext("u1").firestore();
    await assertFails(
      db.collection("marks").doc("m1").set({
        status: "removed"
      }, { merge: true })
    );
  });
});
