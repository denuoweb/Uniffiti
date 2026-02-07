# AGENTS.md (apps/web)

## Scope
Applies to `apps/web/`.

## Product Role
University-first map and maintenance web client.

## Core Flow (Do Not Regress)
- University selection screen appears first.
- Map loads active marks for selected tenant.
- Artist filter supports All + specific artists.
- Marker detail shows photo, coordinates, timestamp, artist.
- Maintenance actions require auth/role/subscription checks.

## Maintenance Auth UX Requirements
Maintain and extend current hardened behavior:
- Pending email-link context is persisted via `shared_preferences`.
- Link completion can be auto-attempted on page load.
- Tenant ambiguity for shared domains must be explicitly resolved by UI.
- Tenant mismatch after link completion must fail safely.

## Key Files
- Selection screen: `lib/src/pages/university_selection_page.dart`
- Map + maintenance UI: `lib/src/pages/map_page.dart`
- Maintenance service: `lib/src/services/maintenance_service.dart`

## Map/UX Constraints
- Preserve stable artist coloring behavior.
- Keep report action mobile-only (QR/deeplink guidance).
- Do not expose maintenance controls as active when unauthorized.

## Validation
- `flutter analyze apps/web`
- `cd apps/web && flutter test`
