# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

---

## [bcea2dd] - 2026-12-25 16:45:36 IST

- **Progression**: `f9cec32` --> `573fb26` --> `bcea2dd`
- **Old Commit Hash**: `f9cec32`
- **New Commit Hash**: `bcea2dd`
- **Timestamp (IST)**: `2026-12-25 16:45:36 IST`
- **Commit Message**: `feat(android): add Android platform scaffolding for SiteSupervisor`

### Progression Summary
Resolved the active `README.md` merge conflict with `origin/main` as `# rithish` and committed the SiteSupervisor Flutter source (`Source-Code/lib/`, `pubspec.yaml`, `pubspec.lock`), totaling 113 tracked files (excluding `.apk` binaries, `local.properties`, and `*.iml`).
Added the `Source-Code/web/` and `Source-Code/android/` platform folders (with `android:label="SiteSupervisor"` in `AndroidManifest.xml`), plus conditional `dart.library.io` exports so web builds compile cleanly without changing Android behavior.
Verified `flutter build web --no-tree-shake-icons` succeeded and served locally at `http://localhost:8080` (HTTP 200); `flutter build apk --debug --no-tree-shake-icons` built `apk/sitesupervisor-1.0.0-debug.apk` (152.51 MB, kept untracked), while `--release` was blocked by Windows Application Control on `gen_snapshot.EXE` and `font-subset.exe`.
Screenshot not captured for this checkpoint (no milestone screenshot saved to `assets/screenshots/`).

### Keylogger Report
No keylogger log exists for this session: `setup/keylogger/Windows/logs/` contains only `.gitkeep`.
Because no `.log` session file was recorded on this machine, no keystroke activity is compared or fabricated for commit `bcea2dd`.
The Windows keylogger (`klog_main.cpp`) requires the Visual Studio "Desktop development with C++" workload to build.

---

## [f9cec32] - 2026-12-24 14:21:13 IST

- **Progression**: `0bc95d4` --> `f9cec32`
- **Old Commit Hash**: `0bc95d4`
- **New Commit Hash**: `f9cec32`
- **Timestamp (IST)**: `2026-12-24 14:21:13 IST`
- **Commit Message**: `docs(plan): define Firebase Spark cloud architecture for SiteSupervisor`

### Progression Summary
Replaced IMPLEMENTATION_PLAN.md with the Phase 02 SiteSupervisor plan targeting Firebase Spark (free) only: Authentication, Cloud Firestore, Firebase Storage, and FCM.
Documented verified Spark quotas and limitations (no Cloud Functions, external free-tier relay needed for targeted push, Storage compression/bucket region, quota controls), offline-first SQLite cache + outbox sync, full Firestore/Storage security rules, roles and permission matrix, 25-phase roadmap, and testing strategy.
Preserved all existing Common-Template requirements and 79 Dart files of local-first source code; no application features were implemented in this phase and no screenshot was captured (planning only).

### Keylogger Report
No keylogger log exists for this session: setup\keylogger\Windows\check.ps1 reported BUILT no, RUNNING no, LOGGING no (klog.exe is missing).
No keylogger content is claimed or fabricated for this commit; setup/keylogger/Windows/logs/ contains only .gitkeep.

---

## [Unreleased] - 2026-12-24 (working tree; not committed)

- **Progression**: 0bc95d4 --> working tree (uncommitted)
- **Old Commit Hash**: 0bc95d4
- **New Commit Hash**: N/A (no commit created; commit approval not requested/granted)
- **Timestamp (IST)**: N/A (working tree; not committed)
- **Commit Message (proposed, not committed)**: feat(sitesupervisor): repair local-first Flutter app and verify static analysis

### Progression Summary
Implemented SiteSupervisor source in the existing Common-Template (Source-Code/lib) as a local-first Flutter/Material 3 codebase: app shell/navigation, dashboard, projects CRUD/detail, daily activities + progress history, workforce registry + attendance, materials inventory + consumption, site photos/observations, daily progress report compilation/preview/PDF service/history, global search/filter, in-app notification/reminder center, and settings (theme/date/preferences/backup-restore UI/service).
Added backup/export/restore service with JSON validation and pre-restore/pre-clear safety backup creation; added settings persistence and theme/date preference wiring.
Repaired compilation errors reported by Flutter 3.50.4 / Dart 3.14.4 analysis: re-encoded 5 Windows-1252 Dart files as UTF-8; implemented missing v7-v11 schema/migration helpers in app_database.dart; added missing model imports in app_store.dart; replaced nonexistent Project.supervisorName with Project.siteSupervisor; replaced undefined AppPrimaryButton, StatusChip and AppSpacing.pagePadding(context) with existing design-system components (AppButton, AppStatusBadge.colored, ResponsiveLayout.pagePadding); fixed syntax, duplicate and undefined-member errors in dashboard_screen.dart, project_detail_screen.dart and settings_screen.dart.
Preserved all features, UI, business logic and database structure (v12); no dependencies upgraded, no features removed, no platform scaffold created.

### Actual Test Results (not fabricated)
- flutter --version (Source-Code): Flutter 3.50.4 / Dart 3.14.4, Android SDK 36.0.0 available via C:\src\flutter\flutter\bin\flutter.bat.
- flutter pub get (initial): SUCCEEDED.
- flutter analyze (Source-Code): 89 issues found - 0 errors, 0 warnings, 89 infos (all deprecated_member_use: 41 package:flutter/material.dart import infos left untouched per no-blanket-migration constraint; 48 deprecated API uses: 10 withOpacity, 32 TextFormField.value, 3 Radio.groupValue, 3 Radio.onChanged).
- flutter test (Source-Code): NOT RUN - no test/ directory exists in the project.
- flutter build apk --release (Source-Code): NOT RUN - no Android platform scaffold in Source-Code (pending approval).
- flutter build appbundle --release (Source-Code): NOT RUN - no Android platform scaffold in Source-Code (pending approval).
- Android compatibility: NOT RUNTIME-VERIFIED (no Android scaffold, no build).
- Web compatibility: NOT RUNTIME-VERIFIED (no web scaffold, no build). Source inspection note: app uses sqflite/path_provider/dart:io in local storage/backup paths and has no web-specific DB/storage adapter.

### Release Artifacts
- Common-Template/apk/: no APK/AAB generated (only existing README.md present). No artifact sizes available.
## [a2b4a70] - 2026-12-10 23:51:22 IST

- **Progression**: `a46535e` --> `57bde24` --> `a2b4a70`
- **Old Commit Hash**: `a46535e`
- **New Commit Hash**: `a2b4a70`
- **Timestamp (IST)**: `2026-12-10 23:51:22 IST`
- **Commit Message**: `chore(template): single-copy agent layout and 5-step build prompt`

### Progression Summary
Removed the duplicate root .agents/, keylogger/ and .opencode/commands copies so setup/ is the single home for the agent.
Added a root opencode.json that registers the nested skill, loads setup/AGENTS.md and defines /commit from setup/COMMIT_COMMAND.md.
Renamed the app folder SRC/ to Source-Code/ and rewrote PROMPT.md as a five-step build plan with commit checkpoints, screenshots, APK and AAB output.
Deleted the 53.63 MB apk/app-release.apk artifact and repointed setup docs, SKILL.md and update_changelog.py to setup/ paths.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-10__22-20-26.log (6.8 KB) covers this session in VS Code on application-02.
It records the OpenCode chat asking which files matter, the request to stop duplicating the agent, and the SRC to Source-Code rename.
It also shows edits to PROMPT.md, README.md and COMMIT_COMMAND.md, plus typing /commit.
A newer log, 2026-12-10__23-00-00.log, is empty, and no root keylogger/ logs exist because that folder was removed.

---

## [a46535e] - 2026-12-10 22:34:40 IST

- **Progression**: `None (Initial Commit)` --> `a46535e`
- **Old Commit Hash**: `None (Initial Commit)`
- **New Commit Hash**: `a46535e`
- **Timestamp (IST)**: `2026-12-10 22:34:40 IST`
- **Commit Message**: `first commit on the opencode`

### Progression Summary
Added the commit-progression-changelog-builder skill and the /commit slash command.
Documented the mandatory two-commit changelog workflow in AGENTS.md and PROMPT.md.
Promoted the keylogger to keylogger/ with logs/.gitkeep tracked and binaries/logs ignored.
Captured the initial project template (docs, assets, APK) in the repository's first commit.

### Keylogger Report
keylogger/Windows/logs/ contains only .gitkeep; no promoted-keylogger .log exists for this session.
The active keylogger is klog_main.exe (pid 11636) running from setup/keylogger/Windows/, writing to setup logs.
Its newest log, 2026-12-10__22-20-26.log, records the VS Code edits and git add/commit typing behind this commit.
No root-path keylog matched this commit; start the promoted keylogger/Windows copy to populate that folder.

---
