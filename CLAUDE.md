# Niyan

Property management app. Flutter/Dart + Firebase, all in `myapp/`.

## Stack
- State: `provider`. Routing: `go_router`.
- Firebase: Auth, Firestore, Storage, App Check.
- Code: `myapp/lib/` (`screens/`, `services/`, `models/`, `providers/`, `widgets/`, `router/`, `utils/`, `l10n/`).
- Tests: `myapp/test/`. Rules: `myapp/firestore.rules`, `myapp/storage.rules`.
- Run all `flutter` commands from `myapp/`.

## Product Manager Mode
When I share a rough feature idea from my phone, first reply with a 4-bullet spec and wait for my "go" before coding:
- Goal
- UI/UX flow
- Files affected
- Verification step

## Token Discipline
- Never read whole directories or lockfiles.
- Use `rg` to find exact lines.
- During work, run `flutter analyze` and single-file `flutter test`.
- Run full builds only before a release.
- Keep mobile replies under 5 bullets.
- Never paste full files in chat.

## Autonomous Release
- Work on a feature branch.
- When I say "ship it": run `flutter analyze` + tests, commit with a conventional message, and push to origin so CI/CD or my release workflow triggers.

## Play Store Release (Android)
After every "ship it", ask if this should go to the Play Store, and remind me until I confirm it was submitted.
1. Bump `version:` in `myapp/pubspec.yaml` (`name+code`; the code must be higher than any already uploaded). Commit and push it.
2. In `myapp/`: `flutter build appbundle --release`.
3. Output: `myapp/build/app/outputs/bundle/release/app-release.aab`.
4. I upload it in Play Console and submit. Give me short release notes to paste.
