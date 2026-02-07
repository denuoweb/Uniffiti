# Uniffiti

Uniffiti is a multi-tenant university graffiti reporting and maintenance platform.

This repository is scaffolded for:
- Flutter mobile app (`apps/mobile`)
- Flutter web app (`apps/web`)
- Shared Dart contracts (`packages/contracts`)
- Shared Flutter UI primitives (`packages/ui_primitives`)
- Firebase Functions backend (`functions`)
- Firebase infra and security rules (`infra/firebase`)

## Quick Start

### Prerequisites
- Flutter SDK (stable)
- Node.js 20+
- Firebase CLI

### Local Flutter setup (ARM64 or x64 Linux)
```bash
git clone --depth 1 --filter=blob:none https://github.com/flutter/flutter.git -b stable /home/den/.local/flutter
export PATH=/home/den/.local/flutter/bin:$PATH
flutter --version
```

### Bootstrap Flutter platform folders
```bash
./scripts/bootstrap_flutter_apps.sh
```

### Install
```bash
npm --prefix functions install
```

### Backend tests
```bash
npm --prefix functions test
npm --prefix functions run test:unit
firebase emulators:exec --project uniffiti-dev --only firestore "npm --prefix functions run test:rules"
npm --prefix functions run test:integration:emulator
```

### Flutter checks
```bash
export PATH=/home/den/.local/flutter/bin:$PATH
flutter pub get --directory apps/mobile
flutter pub get --directory apps/web
flutter analyze apps/mobile
flutter analyze apps/web
cd apps/mobile && flutter test
cd apps/web && flutter test
```

### Local emulators
```bash
firebase emulators:start --project uniffiti-dev
```

## Environments
- `dev`: default for development and emulator testing
- `prod`: production target

## Notes
- Mobile submissions are native-only (Android/iOS).
- Web supports university-first selection flow (Mode A).
- Unclassifiable graffiti is mapped to tenant-scoped `UNREADABLE` artist.
