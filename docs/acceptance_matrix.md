# Acceptance Matrix (MVP Scaffold)

## Implemented Core Paths
- Mobile email-link verification and device registration callable
- GPS-gated submission flow (`<= 3m`, stable updates)
- Submission draft/upload/finalize backend contract
- AI trigger processing with `UNREADABLE` fallback artist
- Mark create/update proximity matching (`5m`)
- Web map university-first flow and artist filtering
- Maintenance remove/restore callable with role+subscription checks
- Scheduled expiration and rejected-image cleanup jobs
- Firestore/Storage security rules with tenant isolation and public/private map behavior

## Automated Validation Included
- Functions unit tests for normalization, distance, and status transitions
- Firestore rules tests via emulator
- Firestore trigger integration tests for `processSubmission` via emulator with fake-AI fixtures (`no-graffiti`, `multi`, `readable-axle`)
- CI workflow with functions checks and Flutter analyze/test jobs

## Maintenance Auth UX Hardening
- Pending maintenance email-link context is persisted and reused for sign-in completion
- Link completion is auto-attempted on page load when an email-link URL is detected
- Ambiguous email-domain to tenant mapping is handled by explicit university selection UI
