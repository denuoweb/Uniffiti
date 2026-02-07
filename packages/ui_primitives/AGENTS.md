# AGENTS.md (packages/ui_primitives)

## Scope
Applies to `packages/ui_primitives/`.

## Purpose
Shared UI building blocks used by mobile and web apps.

## Design and API Rules
- Keep primitives simple and reusable across both apps.
- Avoid app-specific business logic in this package.
- Prefer backward-compatible API evolution for widgets.

## Current Exports
- `AppTheme`
- `AppButton`
- `AppCard`
- `AppSelect`

## Validation
Run consumer app analysis/tests after UI primitive changes:
- `flutter analyze apps/mobile`
- `flutter analyze apps/web`
- `cd apps/mobile && flutter test`
- `cd apps/web && flutter test`
