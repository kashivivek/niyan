# Niyan

Property management app. One Flutter/Dart + Firebase codebase in `myapp/`, shipped as an Android app and a web app.

## Stack
- State: `provider`. Routing: `go_router`.
- Firebase (project `niyan-e2e4e`): Auth, Firestore, Storage, App Check, Hosting.
- Code: `myapp/lib/` (`screens/`, `services/`, `models/`, `providers/`, `widgets/`, `router/`, `utils/`, `l10n/`).
- Tests: `myapp/test/`. Rules: `myapp/firestore.rules`, `myapp/storage.rules`.
- Run all `flutter`, `firebase` and `node tool/...` commands from `myapp/`.

## Both Platforms, Always
Design, build and verify every feature for Android and web. Guard platform-only plugins, and check narrow and wide layouts. If something can't work on one platform, say so in the spec.

## Product Manager Mode
When I share a rough feature idea from my phone, first reply with a 4-bullet spec and wait for my "go" before coding:
- Goal
- UI/UX flow (Android and web)
- Files affected
- Verification step (Android and web)

## Token Discipline
- Never read whole directories or lockfiles.
- Use `rg` to find exact lines.
- During work, run `flutter analyze` and single-file `flutter test`.
- Run full builds only before a release.
- Keep mobile replies under 5 bullets.
- Never paste full files in chat.

## Autonomous Release
- Work on a feature branch.
- When I say "ship it": run `flutter analyze` + tests, commit with a conventional message, and push to origin so CI/CD or my release workflow triggers. Then release to production as below.
- No internal testing or preview links. "ship it" goes live, so stop and tell me if any check or build fails.
- Test the changed behaviour yourself only when it is cheap in tokens.

## Ship (production)
1. `node tool/play_publish.js check`; bump `version:` in `pubspec.yaml` above every listed code.
2. Analyze, test, then build both: `flutter build appbundle --release` and `flutter build web --release --no-tree-shake-icons`.
3. Commit (include `pubspec.lock`), merge into `main`, tag `v<version>`, push `main` and the tag.
4. Android: `node tool/play_publish.js release <notes.txt>`.
5. Web: `firebase deploy --only hosting --project niyan-e2e4e`.
6. If Firestore rules, indexes or Storage rules changed, tell me, then `firebase deploy --only firestore,storage --project niyan-e2e4e`.

## Revert ("revert it")
- Restore the previous tag's app code as a new commit: `git restore --source=<tag> --staged --worktree -- myapp/lib myapp/android myapp/web myapp/assets myapp/pubspec.yaml myapp/pubspec.lock`.
- Then run Ship with a higher version code (Play never accepts a lower one). Restore rules files too if they changed.
- Fastest web-only undo: Firebase console > Hosting > Rollback.
- Warn me before shipping any data migration: code can be reverted, changed data may not.

## Notes
- Play upload key: `~/.keys/niyan-play.json`. Never print or commit it.
- Install on my USB phone: `flutter run --release -d 61191FDCG000YC`.
