# AGENTS.md (packages/contracts)

## Scope
Applies to `packages/contracts/`.

## Purpose
Shared source-of-truth domain contracts between clients.

## Stability Rules
- Wire enum strings are compatibility-critical. Do not rename casually.
- Keep model field names aligned with backend Firestore and callable payloads.
- If contract changes are necessary, update both apps and backend in same change.

## Key Files
- Barrel export: `lib/contracts.dart`
- Enums/wire values: `lib/src/enums.dart`
- Constants: `lib/src/constants.dart`
- Models: `lib/src/models.dart`

## Validation
- `cd packages/contracts && dart test`
