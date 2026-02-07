# AGENTS.md (infra/firebase)

## Scope
Applies to `infra/firebase/`.

## Purpose
Source of truth for Firebase rules, indexes, and local seed process.

## Security Rules Principles
- Enforce tenant isolation first.
- Keep client direct writes restricted for privileged collections.
- Ensure public/private map visibility behavior remains explicit and testable.

## Files
- Firestore rules: `firestore.rules`
- Storage rules: `storage.rules`
- Composite indexes: `firestore.indexes.json`
- Seed script: `seed-dev.mjs`

## When Changing Rules
- Update tests as needed in `functions/tests/firestore.rules.test.ts`.
- Run: `firebase emulators:exec --project uniffiti-dev --only firestore "npm --prefix functions run test:rules"`

## Seed Script Expectations
- Keep seed idempotent.
- Maintain a working demo tenant and maintenance user for emulator workflows.
