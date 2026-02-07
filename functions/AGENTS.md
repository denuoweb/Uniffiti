# AGENTS.md (functions)

## Scope
Applies to `functions/` and its subdirectories.

## Purpose
This package owns all privileged backend operations, AI processing, scheduled jobs, and tenancy/security-critical logic.

## Key Entry Points
- Export hub: `src/index.ts`
- Callable APIs: `src/callables.ts`
- Submission trigger: `src/triggers/processSubmission.ts`
- Scheduled jobs: `src/scheduled/jobs.ts`

## Callable Contract Surface
Maintain these callable names and payload shapes unless intentionally versioning:
- `registerDevice`
- `createSubmissionDraft`
- `finalizeSubmission`
- `setMarkStatus`
- `adminSetUniversitySubscription`

If payloads change, update clients and docs in the same change.

## Submission Processing Rules
- Trigger listens to `submissions/{submissionId}` transitions into `pending_processing`.
- If `USE_FAKE_AI=true`, AI analysis consumes fixture-like path strings directly.
- Otherwise it uses Storage signed URL for model analysis.
- Unclassifiable instances are routed to `UNREADABLE` artist.
- Proximity merge for same artist uses the configured threshold.

## Scheduled Jobs
- `expireOldMarks`: expires marks based on `last_seen_at` + 365 days.
- `purgeRejectedSubmissionImages`: removes rejected images after retention window.

## Security and Data Boundaries
- Never move privileged write paths to clients.
- Enforce role and tenant checks in callables.
- Keep compatibility with Firestore and Storage rules assumptions.

## Testing Requirements
Before finishing backend changes run:
- `npm run typecheck`
- `npm run test:unit`
- `firebase emulators:exec --project uniffiti-dev --only firestore "npm run test:rules"`
- `npm run test:integration:emulator` for trigger/AI/mark pipeline changes

## Integration Test Fixtures
`tests/processSubmission.integration.test.ts` uses fake fixture path semantics:
- `no-graffiti` => reject
- `multi` => readable + unreadable instances
- `readable-axle` => deterministic readable artist for proximity tests

Keep these fixture names and fake-AI behavior aligned.
