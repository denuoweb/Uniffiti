# AGENTS.md

## Scope
This file applies to the entire repository unless a deeper `AGENTS.md` overrides part of it.

## Project Overview
Uniffiti is a multi-tenant graffiti reporting platform with:
- `apps/mobile`: Flutter mobile reporter app (Android/iOS flow).
- `apps/web`: Flutter web map + maintenance app.
- `functions`: Firebase Functions (TypeScript) backend.
- `packages/contracts`: Shared Dart contracts/enums/constants.
- `packages/ui_primitives`: Shared Flutter UI primitives.
- `infra/firebase`: Firestore/Storage rules, indexes, and seed tooling.

## Product Decisions Already Locked
Keep these decisions unless explicitly changed by product direction:
- Web flow is `Mode A`: university selection first.
- Submission is mobile-only.
- Unclassifiable graffiti maps to tenant-scoped `UNREADABLE` artist.
- MVP scope is SHALL requirements first; optional correction tools are deferred.

## Non-Negotiable System Invariants
- Tenant isolation must be enforced in backend and rules.
- Client apps must not gain direct privileged write access.
- Maintenance mutations must remain gated by role and subscription.
- Mark status transitions stay `active <-> removed`; `expired` is scheduler-managed.
- Enum wire values in contracts and backend must stay stable.

## Environment and Tooling
- Node 20+
- Firebase CLI
- Flutter SDK (installed locally at `/home/den/.local/flutter`)
- For local shell sessions: `export PATH=/home/den/.local/flutter/bin:$PATH`

## Required Validation by Change Type
- Backend (`functions`):
  - `npm --prefix functions run typecheck`
  - `npm --prefix functions run test:unit`
  - `firebase emulators:exec --project uniffiti-dev --only firestore "npm --prefix functions run test:rules"`
  - `npm --prefix functions run test:integration:emulator` for trigger pipeline changes
- Web/mobile:
  - `flutter analyze apps/web`
  - `flutter analyze apps/mobile`
  - `cd apps/web && flutter test`
  - `cd apps/mobile && flutter test`
- Contracts:
  - `cd packages/contracts && dart test`

## Change Discipline
- Prefer minimal, targeted edits that preserve existing architecture.
- Update docs/runbooks when behavior changes.
- Keep fake-AI test fixtures and emulator test flow working.
- Do not commit secrets/API keys.

## Where to Read Next
- Backend specifics: `functions/AGENTS.md`
- Web specifics: `apps/web/AGENTS.md`
- Mobile specifics: `apps/mobile/AGENTS.md`
- Contracts specifics: `packages/contracts/AGENTS.md`
- Firebase infra specifics: `infra/firebase/AGENTS.md`
