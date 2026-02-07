# AGENTS.md (apps/mobile)

## Scope
Applies to `apps/mobile/`.

## Product Role
Native reporter client for:
- email-link verification
- device registration
- GPS-gated camera reporting
- photo preview and submission state tracking

## Core Flow (Do Not Regress)
1. Email link sign-in.
2. Register installation via `registerDevice`.
3. Require stable GPS <= 3m before camera enable.
4. Capture and preview photo (accept/retake).
5. Draft -> upload -> finalize submission via callables.

## Key Files
- App entry: `lib/main.dart`
- Auth flow: `lib/src/services/auth_service.dart`
- Report flow: `lib/src/pages/new_report_page.dart`
- Submission API wiring: `lib/src/services/submission_service.dart`

## Requirements to Preserve
- Camera button disabled until stable threshold is reached.
- Timeout guidance shown when high-accuracy fix is not achieved.
- Submission retry path should remain explicit (no silent data loss).
- Use shared constants/contracts where applicable.

## Config Pattern
Use `String.fromEnvironment` values centralized in `lib/src/config/app_env.dart`.
Do not hardcode project-specific secrets.

## Validation
- `flutter analyze apps/mobile`
- `cd apps/mobile && flutter test`
