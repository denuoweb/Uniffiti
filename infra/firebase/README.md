# Firebase Infra

This folder contains Firebase rules/indexes and emulator utilities.

## Files
- `firestore.rules`: tenant isolation and read/write control
- `storage.rules`: storage access control for submission images
- `firestore.indexes.json`: required composite indexes
- `seed-dev.mjs`: emulator seed script for demo tenant/user

## Seed usage
Run while emulators are active:
```bash
npm --prefix functions run seed:dev
```
