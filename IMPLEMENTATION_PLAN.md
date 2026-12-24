# SiteSupervisor — Implementation Plan (Firebase Spark / Free Plan)

**Application:** SiteSupervisor  
**Domain:** Smart construction site management & daily progress reporting  
**Repository:** `https://github.com/SOCS-Elite-WR-2027/Common-Template.git`  
**Working folder:** `Source-Code/` (all `flutter` commands run here)  
**Backend:** Firebase **Spark (No-cost / Free) plan only** — never Blaze, no paid services, no billing account  
**Status:** Phase 02 planning document — **no application features implemented yet**. Awaiting explicit approval before Phase 03.

---

## 1. Goal & Vision (Restated)

**Statement:** SiteSupervisor is a cloud-connected construction site management app for project managers, site supervisors, engineers and workers to record daily site work, workforce attendance, material usage, photographs and progress updates, and automatically generate professional daily progress reports.

**Outcome (done looks like):** A signed-in user with a role and project membership opens the app, sees a live project community feed, stories and gallery, chats with individuals and project groups, logs tasks, attendance, materials and daily site progress, and generates a factual PDF daily report assembled strictly from saved database records. All data synchronizes via Firebase when online and remains usable offline via the existing SQLite cache, with Material 3 light/dark UI and responsive mobile/web layouts.

**Original identity:** Facebook-inspired project community (feed, posts, reactions, comments, notifications), WhatsApp-inspired team communication (1:1 and group chat, delivery/read indicators, presence, media/docs), Instagram-inspired visual progress (stories, galleries, captions, before/after, timelines) — all with original SiteSupervisor branding; no copied logos or exact UIs.

### 1.1 Template Constraints Preserved (Common-Template / PROMPT.md)

- Keep four top-level folders: `Source-Code/`, `apk/`, `assets/`, `setup/`. Never duplicate `setup/.agents/` or `setup/keylogger/` at repo root.
- Preserve `PROMPT.md`, `setup/AGENTS.md`, `setup/COMMIT_COMMAND.md`, `opencode.json`, `CHANGELOG.md`, `apk/README.md`, `assets/README.md`.
- **Commit workflow:** every checkpoint lists changed files and proposes a message; ask for approval before staging/committing/pushing. Every commit uses `commit-progression-changelog-builder` → primary commit + separate `docs(changelog): record progression for <hash>` + push to `origin`. Never force-push.
- Screenshots from real `flutter run -d chrome --web-port=8080` runs saved as `assets/screenshots/NN-short-name.png` (never fabricated/reused).
- Release artifacts: `flutter build apk --release` → `apk/sitesupervisor-1.0.0.apk`; `flutter build appbundle --release` → `apk/sitesupervisor-1.0.0.aab`; do not commit `.apk`/`.aab` unless asked.
- Never commit secrets, service-account keys, or `android/local.properties`.
- Windows keylogger status reported via `setup\keylogger\Windows\check.ps1` (actual output only).

### 1.2 Existing Repository Baseline (Phase 01 Audit)

`Source-Code/lib` already contains **79 Dart files** implementing a working **local-first** app: Material 3 light/dark theme + reusable design system, `AppShell` (7 destinations), `AppStore` ChangeNotifier, SQLite `AppDatabase` v12 (13 tables), project CRUD, activities + progress history, worker registry + duplicate-safe attendance, material inventory + validated consumption, site photos, observations, in-app notifications, global search, automatic daily progress report compilation, PDF service, preview/export, JSON backup/restore, and `AppSettingsController`.

**Decision:** Preserve and refactor this codebase in place. SQLite becomes the **offline cache / outbox**; Firebase Firestore becomes the **cloud source of truth** when online. No replacement project is created. Android/Web platform scaffolds, `test/`, screenshots and release artifacts are added incrementally in later phases.

---

## 2. Firebase Spark (Free) Architecture & Limitations

### 2.1 Services Selected (all available on Spark)

| Service | Use | Spark free quota (verified on firebase.google.com/pricing) |
|---|---|---|
| **Firebase Authentication** | Email/password registration, login, password reset, persistent sessions | 50,000 monthly active users (email/password only; **no phone/SMS auth** — billed) |
| **Cloud Firestore (Standard)** | All cloud collections, real-time sync, transactions, queries | 1 GiB stored, 20K document writes/day, 50K reads/day, 20K deletes/day, 10 GiB egress/month |
| **Firebase Storage** | Construction photos, stories, PDFs and documents | Supported on Spark: `*.firebasestorage.app` buckets in `us-central1`/`us-west1`/`us-east1` → 5 GB-months, 5K uploads/month, 50K downloads/month, 100 GB download/month; legacy `*.appspot.com` → 5 GB, 20K uploads/day, 50K downloads/day, 1 GB download/day. **Use a `us-central1` bucket and compress uploads.** |
| **Firebase Cloud Messaging (FCM)** | Push notification delivery to Android/Web clients | No-cost messaging service on Spark |

**Explicitly NOT used (Blaze-only / paid):** Cloud Functions, Cloud Run, App Hosting, Cloud Build, Phone Auth, SQL Connect, BigQuery beyond sandbox, any paid quota overages. **No billing account is attached.**

### 2.2 Spark Limitations & Free-Compatible Mitigations (Documented Honestly)

| Limitation | Impact | Mitigation |
|---|---|---|
| **Cloud Functions require Blaze** | No server-side triggers for FCM fan-out, TTL cleanup, or admin claims | All business logic runs in Flutter + Firestore Security Rules + transactions/batches. Daily report aggregation is client-side from real saved records; PDFs generated locally with existing `pdf`/`printing`. |
| **FCM "send" requires a trusted server** | FCM SDK on the app can **subscribe/receive**, but cannot send pushes to other users by itself | **In-app real-time notifications** via Firestore `notifications/{id}` always work free. For push delivery, provide an **optional external free-tier notification relay** (e.g., Cloudflare Worker or a local/admin script using FCM HTTP v1 with a service-account key stored **outside this repository**) plus client topic subscriptions. Push is reported as "available when relay is configured"; never claimed to work without a sender. |
| **Firestore 20K writes/day, 50K reads/day, 1 GiB** | Unbounded snapshot listeners or presence chatter can exhaust quotas | Pagination (`limit(20–50)`), cursor-based "load more", dispose listeners on screen exit, SQLite read cache, throttled presence heartbeat (e.g., 5 min), batched read receipts, denormalized counters updated in transactions, `expiresAt` queries + optional free Firestore TTL for stories. |
| **Storage 5K uploads/month (new buckets)** | Raw multi-MB photos burn quota and bandwidth | Single compressed JPEG per upload (max 1600 px, quality ~75, target < 300 KB), deferred thumbnail upload only for gallery items, max 15 MB/photo and 10 MB/PDF, dedupe by hash, delete replaced/orphaned files, local file cache. |
| **No server-side custom claims** | Roles cannot be minted by Admin SDK on Spark | Roles and project membership stored in Firestore (`users/{uid}`, `project_members/{projectId}_{uid}`) and enforced in **Firestore & Storage Security Rules** via `get()`/`firestore.get()`. Role changes take effect immediately on next read. |
| **No server-side atomic cross-user validation** | Client must be treated as untrusted | All writes validated in Security Rules (schema, field types, sizes, membership, role, `authorId == request.auth.uid`), atomic multi-doc edits via `WriteBatch`/transactions, deterministic IDs to prevent duplicate attendance/direct chats. |
| **Client configuration is public on Web/Android** | Config strings are not secrets | Load Firebase options from `--dart-define` environment variables at runtime; no hardcoded keys in source. Never commit `google-services.json`, `firebase_options.dart` with real values, or service-account JSON. Add generated config files to `.gitignore`. Use Firebase App Check (free) once configured. |
| **Quotas are project-wide** | Demo/testing traffic shares quota with production | Use Firebase Emulator Suite locally for development/tests; reserve real Spark project for demonstration. |

### 2.3 Offline-First + Cloud Sync Model

```
UI (Material 3 screens/widgets)
      │  reads/writes
State controllers (ChangeNotifier / ValueNotifier, preserving AppStore pattern)
      │
SyncRepository (per domain: projects, tasks, attendance, ...)
   ├── Local SQLite (AppDatabase v12 + sync_outbox + sync_meta)  ← offline source of truth for pending edits
   └── Firebase Firestore / Storage / Auth / FCM                  ← cloud source of truth when online
```

- **Cloud-first read, offline fallback:** when online, subscribe to Firestore collections the user is authorized for and upsert snapshots into SQLite; when offline or on error, read SQLite cache and show an offline banner.
- **Write path:** validate locally → write SQLite + append `sync_outbox` event → attempt Firestore write; on success clear outbox row and refresh cache; on failure keep queued with exponential backoff on connectivity recovery.
- **Conflict policy:** append-only/social/messaging records are immutable (no conflicts); editable documents use `updatedAt` server timestamp + **server-wins** on shared fields; report drafts use `baseRevision` and prompt the user on divergent edits.
- **Deterministic IDs prevent duplicates:** `attendance_{projectId}_{workerId}_{yyyy-MM-dd}`, `dm_{uidA}_{uidB}` (sorted), `daily_log_{projectId}_{yyyy-MM-dd}`, `reaction_{postId}_{uid}`, `story_view_{storyId}_{uid}`.
- **Local-only legacy data migration:** optional Phase 24 "Upload local data to Firebase" action that copies existing SQLite records into Firestore using the signed-in user's UID, preserving project references and never fabricating records.

---

## 3. Application Architecture

### 3.1 Layered, Feature-First Structure

`ui → state → domain ← data (local + remote)` with `firebase/` infrastructure injected via `FirebaseServiceLocator`:

| Layer | Responsibility |
|---|---|
| `ui/` | Screens, reusable widgets, responsive `AppShell`, navigation, empty/loading/error states |
| `state/` | `AuthController`, `SyncController`, `AppStore` (local), feature controllers (feed, chat, stories, gallery, tasks, attendance, materials, logs, reports, notifications, search, calendar, analytics) |
| `domain/` | Pure-Dart entities, enums, validation/business rules (inventory math, attendance uniqueness, report aggregation), repository contracts |
| `data/local/` | Existing SQLite `AppDatabase` v12 + DAOs + models + `sync_outbox`/`sync_meta` + file cache + backup service |
| `data/remote/` | Firestore DTOs/mappers, `Firestore*Dao`, `Cloud*Repository`, Storage upload service, FCM token service |
| `firebase/` | `FirebaseBootstrap` (options from dart-defines), Auth, Firestore, Storage, Messaging instances, connectivity/sync engine |
| `core/` | Theme (light/dark), spacing/radius/typography, responsive layout, design-system widgets, result/error types, image compression, date utils |
| `services/` | Existing `DailyReportPdfService`, share/export, notification dispatcher |

### 3.2 Target Folder Structure (`Source-Code/`)

```text
Source-Code/
  pubspec.yaml                 # existing + firebase_core/auth/firestore/storage/messaging,
                               # cloud_firestore, firebase_storage, firebase_messaging,
                               # firebase_auth, fl_chart, connectivity_plus, file_picker,
                               # cached_network_image, path_provider; no paid SDKs
  analysis_options.yaml
  lib/
    main.dart                  # FirebaseBootstrap + settings + AppStore + SyncController init
    app.dart                   # MaterialApp, light/dark theme, AuthGate → Welcome / AppShell
    firebase/
      firebase_bootstrap.dart  # FirebaseOptions from --dart-define, Firebase.initializeApp
      firebase_references.dart # Auth, Firestore, Storage, Messaging singletons
      connectivity_service.dart
      sync_engine.dart         # outbox drain, Firestore→SQLite mirror, conflict policy
      security_rules_helper.dart # client-side permission checks (mirrors server rules)
    core/
      constants/ (app_constants.dart, firebase_paths.dart, sync_constants.dart)
      theme/ (existing: app_colors, app_theme, app_radius, app_spacing, app_text_styles)
      responsive/ (existing: responsive_layout.dart)
      widgets/ (existing: app_button, app_card, app_empty_state, app_progress,
                app_section_header, app_status_indicator, app_text_field)
      utils/ (date_utils.dart, validators.dart, image_compressor.dart, result.dart)
    domain/
      entities/ (existing 12 + user_profile, project_member, post, comment, reaction,
                 story, gallery_item, task, attendance_record, material_movement,
                 daily_log, daily_report, chat_conversation, chat_message,
                 app_notification, calendar_event)
      enums/ (project_status.dart, user_role.dart, report_status.dart,
              task_status.dart, priority.dart, post_type.dart, message_status.dart)
      repositories/ (abstract contracts for each cloud/local repository)
      rules/ (inventory_rules.dart, attendance_rules.dart, report_aggregator.dart)
    data/
      local/
        db/ (app_database.dart [v12 → v13+ migrations], sync_tables.dart)
        dao/ (existing project_dao, project_record_dao, notification_dao + sync_outbox_dao)
        models/ (existing 12 + sync_outbox_model.dart)
        backup/ (backup_service.dart — existing)
      remote/
        dto/ (firestore JSON mappers with fromFirestore/toFirestore + serverTimestamp)
        dao/ (firestore_project_dao.dart, firestore_post_dao.dart, firestore_chat_dao.dart, ...)
        repositories/ (cloud_auth_repository.dart, cloud_project_repository.dart,
                       cloud_feed_repository.dart, cloud_chat_repository.dart,
                       cloud_story_repository.dart, cloud_gallery_repository.dart,
                       cloud_task_repository.dart, cloud_attendance_repository.dart,
                       cloud_inventory_repository.dart, cloud_log_repository.dart,
                       cloud_report_repository.dart, cloud_notification_repository.dart,
                       cloud_calendar_repository.dart)
        storage/ (firebase_media_service.dart — compress, upload, download, delete)
        fcm/ (fcm_service.dart — token registration, topic subscribe, foreground handler)
        repositories/ (project_repository_impl.dart — existing, updated)
      models/ (existing 12 models)
    state/
      app_store.dart             # existing local store, retained
      app_settings_controller.dart # existing
      auth_controller.dart
      sync_controller.dart
      feed_controller.dart, chat_controller.dart, story_controller.dart,
      gallery_controller.dart, task_controller.dart, attendance_controller.dart,
      inventory_controller.dart, daily_log_controller.dart, report_controller.dart,
      notification_controller.dart, search_controller.dart, calendar_controller.dart,
      analytics_controller.dart
    services/
      daily_report_pdf_service.dart # existing, extended with 12-section cloud-sourced report
      share_service.dart
    ui/
      navigation/ (app_destinations.dart, app_shell.dart, auth_gate.dart)
      screens/
        auth/ (welcome_screen, login_screen, register_screen, forgot_password_screen,
               profile_setup_screen)
        home/ (home_dashboard_screen, analytics_screen)
        projects/ (projects_screen, project_form_screen, project_detail_screen,
                   team_management_screen)
        feed/ (activity_feed_screen, post_composer_screen, post_detail_screen)
        stories/ (story_ring_bar.dart, story_viewer_screen, story_create_screen)
        gallery/ (photo_gallery_screen, photo_detail_screen, before_after_screen)
        tasks/ (tasks_kanban_screen, task_form_screen, task_detail_screen)
        workforce/ (workforce_screen, worker_form_screen, worker_detail_screen,
                    attendance_screen, attendance_stats_screen)
        materials/ (materials_screen, material_form_screen, material_usage_screen)
        daily_logs/ (daily_log_form_screen, daily_log_history_screen)
        reports/ (reports_screen, daily_report_preview_screen, report_review_screen)
        chat/ (conversations_screen, chat_screen, group_create_screen, group_info_screen)
        notifications/ (notifications_screen, notification_preferences_screen)
        search/ (global_search_screen)
        calendar/ (calendar_screen, event_form_screen)
        profile/ (profile_screen, profile_edit_screen)
        observations/ (existing)
        settings/ (settings_screen)
      widgets/ (post_card, comment_sheet, story_circle, message_bubble, attachment_preview,
                presence_dot, report_section_card, chart_card, existing shared components)
  firebase.json
  firestore.rules
  firestore.indexes.json
  storage.rules
  test/
    unit/ (domain rules, report aggregator, inventory, validators, mappers)
    widget/ (auth, shell, feed, chat, forms, reports)
    integration/ (Firebase Emulator Suite rules + sync tests)
    helpers/ (fake_data.dart, fake_repositories.dart, test_app.dart)
```

```text
Common-Template/
  PROMPT.md, README.md, CHANGELOG.md, IMPLEMENTATION_PLAN.md, opencode.json
  apk/ (README.md + generated .apk/.aab, not committed)
  assets/screenshots/ (NN-short-name.png from real Chrome runs)
  setup/ (AGENTS.md, COMMIT_COMMAND.md, .agents/, keylogger/)
```

### 3.3 Main Navigation (5 Primary Sections per Phase 04)

Material 3 `NavigationBar` on compact screens, `NavigationRail` on medium/expanded:

1. **Home** — dashboard + analytics + active stories strip
2. **Projects** — projects, team, tasks (Kanban), workforce, materials, daily logs, calendar
3. **Activity** — Facebook-style feed, posts, reactions/comments
4. **Messages** — WhatsApp-style 1:1 + group conversations
5. **Profile** — user profile, assigned projects, notifications, report approvals, settings

Contextual FAB: "Create Update" (post/log/task/photo chooser). AppBar actions: global search, notifications, theme toggle. Secondary access to Gallery/Reports via Home and Project Detail. All destinations keep active states, smooth `AnimatedSwitcher` transitions and correct icons.

---

## 4. Authentication, User Roles & Permissions

### 4.1 Authentication Flow (Phase 05)

- Firebase Auth **email/password** only (`createUserWithEmailAndPassword`, `signInWithEmailAndPassword`, `sendPasswordResetEmail`, `signOut`, `authStateChanges()`).
- Persistent sessions handled by Firebase Auth SDK (local token persistence). Welcome screen is shown when unauthenticated; `AuthGate` switches to `AppShell` on sign-in.
- Registration → profile creation screen: display name, designation, phone, role selection (Project Manager / Site Supervisor / Engineer / Worker), profile photo upload to Storage, `users/{uid}` document creation in a batch. Role is **not** editable by the user (only Project Manager can change via team management).
- Password strength/min-length validation on all forms; friendly FirebaseAuthException messages; loading/success/error feedback everywhere.

### 4.2 Roles & Permission Matrix

| Capability | Project Manager | Site Supervisor | Engineer | Worker |
|---|---|---|---|---|
| Create/edit/archive projects, assign manager/team | ✅ | ❌ | ❌ | ❌ |
| Manage team membership & invitations | ✅ | View | View | View |
| Create posts/announcements/stories/gallery | ✅ | ✅ | ✅ | ✅ (own project) |
| Delete own posts/photos; delete any (project admin) | ✅ (any) | ✅ (own) | ✅ (own) | ✅ (own) |
| Create/edit/assign tasks, Kanban updates | ✅ | ✅ | ✅ | ❌ (view assigned) |
| Register workers, mark attendance, check-in/out | ✅ | ✅ | ✅ | ✅ (self check-in) |
| Add materials, incoming stock, record consumption | ✅ | ✅ | ✅ | ❌ (view) |
| Create/edit/submit daily site log & auto-generate PDF | ✅ | ✅ | ✅ | ❌ (view) |
| Review/approve/reject daily reports | ✅ | ❌ | ❌ | ❌ |
| Create project group chats & manage admins/members | ✅ | ✅ (project member) | ✅ | ✅ (member) |
| Create/edit calendar events | ✅ | ✅ | ✅ | ❌ |
| View analytics, search (project-scoped) | ✅ | ✅ | ✅ | ✅ (assigned projects) |

Authorization in rules uses `users/{uid}.role` + `project_members/{projectId}_{uid}` documents (`role`, `joinedAt`, `active`). Every project-related record carries `projectId`; rules require active membership for reads and role checks for writes.

---

## 5. Firestore Database Schema & Relationships

All collections use UUID or deterministic IDs; every document includes `createdAt`, `updatedAt`, `createdBy`, `projectId` (where project-scoped), and `syncStatus`/`lastSyncedAt` in the local SQLite mirror. Timestamps use Firestore `serverTimestamp()`.

### 5.1 Core Identity & Projects

| Collection / Doc | Key Fields | Notes |
|---|---|---|
| `users/{uid}` | `email`, `displayName`, `designation`, `phone`, `role`, `photoUrl`, `coverUrl`, `presence {isOnline, lastSeen}`, `notificationPrefs`, `active`, `createdAt`, `updatedAt` | Role: `project_manager`, `site_supervisor`, `engineer`, `worker` |
| `projects/{projectId}` | `name`, `code`, `location`, `clientName`, `siteSupervisor`, `managerId`, `startDate`, `expectedCompletionDate`, `status`, `description`, `progressPercent`, `isArchived`, `memberCount`, `createdBy`, `createdAt`, `updatedAt` | `status`: `planned`, `active`, `on_hold`, `completed`, `archived` |
| `project_members/{projectId}_{uid}` | `projectId`, `uid`, `projectRole`, `invitedBy`, `joinedAt`, `active` | Membership gate for every rule; invitation = create doc by PM |
| `workers/{workerId}` | `workerCode`, `fullName`, `jobRole`, `contactNumber`, `projectId`, `employmentStatus`, `createdAt`, `updatedAt` | Workforce registry (maps existing `workers` table) |

### 5.2 Facebook-Inspired Community

| Collection | Key Fields | Relationships / Rules |
|---|---|---|
| `posts/{postId}` | `projectId`, `authorId`, `authorName`, `type` (`progress`, `announcement`, `task`, `workforce`, `material`, `general`), `body`, `attachmentPaths[]`, `likeCount`, `commentCount`, `reactionCounts`, `createdAt`, `updatedAt` | `projectId → projects`; members read, author/PM edit/delete |
| `post_reactions/{postId}_{uid}` | `postId`, `uid`, `reaction` (`like`, `celebrate`, `support`), `createdAt` | Deterministic ID; one reaction/user; transactional counter update |
| `comments/{commentId}` | `postId`, `projectId`, `authorId`, `authorName`, `parentId?`, `body`, `createdAt`, `updatedAt` | `parentId → comments` (replies); author/PM delete; increments `post.commentCount` |
| `stories/{storyId}` | `projectId`, `authorId`, `imagePath`, `caption`, `createdAt`, `expiresAt` | `expiresAt = createdAt + 24h`; TTL/free query filter; members read |
| `story_views/{storyId}_{uid}` | `storyId`, `uid`, `viewedAt` | Viewer information; write-once by viewer |

### 5.3 Instagram-Inspired Visual Progress

| Collection | Key Fields | Relationships / Rules |
|---|---|---|
| `gallery_items/{photoId}` | `projectId`, `reportId?`, `logId?`, `authorId`, `imagePath`, `thumbnailPath`, `caption`, `category` (`progress`, `safety`, `quality`, `issue`, `before`, `after`), `takenAt`, `pairId?`, `createdAt`, `updatedAt` | `pairId` links before/after pair (`slot: before|after`); date + category filters; timeline & full-screen viewer; download only for members |

### 5.4 Construction Management

| Collection | Key Fields | Relationships / Rules |
|---|---|---|
| `tasks/{taskId}` | `projectId`, `title`, `description`, `assignedUids[]`, `deadline`, `priority` (`low`, `medium`, `high`, `critical`), `status` (`pending`, `in_progress`, `completed`, `blocked`), `completionPercent`, `photoPaths[]`, `createdBy`, `createdAt`, `updatedAt` | Kanban columns by `status`; `task_history/{historyId}` append-only status/percent audit trail |
| `attendance/{projectId}_{workerId}_{yyyy-MM-dd}` | `projectId`, `workerId`, `workerName`, `date`, `status` (`present`, `absent`, `half_day`), `checkInAt?`, `checkOutAt?`, `hoursWorked?`, `remarks`, `markedBy`, `createdAt`, `updatedAt` | Deterministic ID ⇒ **duplicate prevention**; daily/project summaries computed from records |
| `material_items/{materialId}` | `projectId`, `name`, `category` (`cement`, `steel`, `sand`, `bricks`, `aggregate`, `other`), `unit`, `openingStock`, `availableQuantity`, `minimumStockLevel`, `supplierName`, `notes`, `createdAt`, `updatedAt` | Low-stock alert when `availableQuantity <= minimumStockLevel`; computed from ledger |
| `material_movements/{movementId}` | `projectId`, `materialId`, `type` (`incoming`, `consumption`), `quantity`, `unit`, `movementDate`, `referenceNo`, `description`, `recordedBy`, `createdAt` | Append-only ledger; transaction validates `incoming >= 0`, `consumption > 0`, `remaining >= 0`; updates `material_items.availableQuantity` |
| `daily_logs/{projectId}_{yyyy-MM-dd}` | `projectId`, `reportDate`, `completedWork`, `ongoingWork`, `pendingWork`, `challenges`, `delays`, `supervisorRemarks`, `photoPaths[]`, `attendanceSummaryRef`, `materialUsageSummaryRef`, `status` (`draft`, `submitted`), `authorId`, `createdAt`, `updatedAt` | Deterministic ID; draft saving + validation + submission; feeds report generator |
| `daily_reports/{reportId}` | `projectId`, `reportDate`, `logId`, `projectName`, `projectLocation`, `managerName`, `supervisorName`, `sections` (12 structured sections assembled from actual records), `status` (`draft`, `submitted`, `approved`, `rejected`), `generatedBy`, `reviewedBy`, `reviewNote`, `reviewedAt`, `createdAt`, `updatedAt` | Immutable factual snapshot on submission; manager review changes `status` only; PDF generated locally from snapshot |
| `site_observations/{observationId}` | `projectId`, `observedAt`, `category`, `title`, `description`, `priority`, `resolutionStatus`, `createdBy`, `createdAt`, `updatedAt` | Migrated from existing local table |
| `events/{eventId}` | `projectId`, `title`, `type` (`milestone`, `deadline`, `attendance`, `log`, `meeting`), `startAt`, `endAt`, `description`, `createdBy`, `createdAt`, `updatedAt` | Calendar month/week view + task deadlines + report dates |

### 5.5 Messaging & Notifications

| Collection | Key Fields | Relationships / Rules |
|---|---|---|
| `conversations/{conversationId}` | `type` (`direct`, `group`), `projectId?`, `name?`, `photoPath?`, `memberUids[]`, `adminUids[]`, `lastMessageText`, `lastMessageAt`, `lastMessageSenderId`, `unreadCounts` map, `createdBy`, `createdAt`, `updatedAt` | Direct ID `dm_{uidA}_{uidB}` sorted; group access restricted to active project members; only admins add/remove members |
| `conversations/{conversationId}/messages/{messageId}` | `senderId`, `senderName`, `type` (`text`, `image`, `pdf`, `document`), `text`, `attachmentPath?`, `fileName?`, `fileSize?`, `createdAt`, `deliveredTo` map, `readBy` map, `deletedFor[]`, `deletedAt?` | `limitToLast(50)` pagination; delivery/read indicators; batched read receipts |
| `notifications/{notificationId}` | `recipientUid`, `type`, `title`, `body`, `projectId?`, `referenceId?`, `isRead`, `createdAt` | Generated on interactions/assignments/alerts/reports; user can read/delete; preferences in `users/{uid}.notificationPrefs` |
| `fcm_tokens/{uid}_{tokenId}` | `uid`, `token`, `platform`, `updatedAt` | Owner-only writes; used only by optional external relay, never from app |

### 5.6 Indexes (`firestore.indexes.json`)

Composite indexes for: `posts(projectId ASC, createdAt DESC)`, `tasks(projectId ASC, status ASC, deadline ASC)`, `attendance(projectId ASC, date DESC)`, `material_movements(projectId ASC, materialId ASC, movementDate DESC)`, `gallery_items(projectId ASC, takenAt DESC)`, `gallery_items(projectId ASC, category ASC, takenAt DESC)`, `daily_reports(projectId ASC, reportDate DESC)`, `notifications(recipientUid ASC, isRead ASC, createdAt DESC)`, `stories(projectId ASC, expiresAt ASC)`, `events(projectId ASC, startAt ASC)`, `conversations(memberUids ARRAY_CONTAINS, lastMessageAt DESC)`.

### 5.7 Local SQLite Additions (v13 Migration, Preserving v12 Data)

Add `sync_outbox(id, collection, doc_id, operation, payload_json, created_at, attempts, last_error)`, `sync_meta(collection, doc_id, cloud_updated_at, last_synced_at, dirty)`, plus `syncStatus`/`cloudId` columns on mirrored tables. All existing v12 tables and migrations stay untouched; migration v12→v13 is additive.

---

## 6. Security Rules (Spark-Compatible, No Cloud Functions)

### 6.1 Firestore Rules (`firestore.rules`)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function signedIn() { return request.auth != null; }
    function uid() { return request.auth.uid; }
    function userDoc() { return get(/databases/$(database)/documents/users/$(uid())).data; }
    function role() { return signedIn() ? userDoc().role : ''; }
    function isPM() { return role() == 'project_manager'; }
    function isSupervisor() { return role() == 'site_supervisor'; }
    function isEngineer() { return role() == 'engineer'; }
    function canManageSite() { return isPM() || isSupervisor() || isEngineer(); }
    function isMember(pid) {
      return signedIn() && exists(/databases/$(database)/documents/project_members/$(pid + '_' + uid()));
    }
    function isActiveMember(pid) {
      return isMember(pid) &&
        get(/databases/$(database)/documents/project_members/$(pid + '_' + uid())).data.active == true;
    }
    function isProjectAdmin(pid) {
      return isPM() ||
        (isActiveMember(pid) && get(/databases/$(database)/documents/project_members/$(pid + '_' + uid())).data.projectRole == 'admin');
    }
    function validText(s, max) { return s is string && s.size() <= max; }
    function ownDoc(uidField) { return request.resource.data[uidField] == uid(); }

    match /users/{userId} {
      allow read: if signedIn() && (userId == uid() || isPM());
      allow create: if signedIn() && userId == uid()
        && validText(request.resource.data.displayName, 80)
        && request.resource.data.role in ['project_manager','site_supervisor','engineer','worker']
        && request.resource.data.active == true;
      allow update: if signedIn() && (userId == uid() || isPM())
        && (isPM() || request.resource.data.role == resource.data.role)
        && request.resource.data.active == resource.data.active;
      allow delete: if false;
    }

    match /projects/{projectId} {
      allow read: if signedIn() && (isActiveMember(projectId) || isPM());
      allow create: if isPM() && validText(request.resource.data.name, 120)
        && request.resource.data.createdBy == uid();
      allow update: if isPM() || isProjectAdmin(projectId);
      allow delete: if false; // archive only (isArchived = true)
    }

    match /project_members/{memberId} {
      allow read: if signedIn() && (isPM() || isActiveMember(resource.data.projectId));
      allow create, update, delete: if isPM();
    }

    match /posts/{postId} {
      allow read: if isActiveMember(resource.data.projectId);
      allow create: if isActiveMember(request.resource.data.projectId)
        && ownDoc('authorId') && validText(request.resource.data.body, 5000)
        && request.resource.data.likeCount == 0 && request.resource.data.commentCount == 0;
      allow update: if isActiveMember(resource.data.projectId)
        && (resource.data.authorId == uid() || isProjectAdmin(resource.data.projectId))
        && request.resource.data.authorId == resource.data.authorId;
      allow delete: if isActiveMember(resource.data.projectId)
        && (resource.data.authorId == uid() || isPM());
    }
    // post_reactions, comments: deterministic IDs, author == uid(), membership required,
    // counter updates only via +-1 increments in a transaction; parentId validates reply exists.

    match /stories/{storyId} {
      allow read: if isActiveMember(resource.data.projectId)
        && resource.data.expiresAt > request.time;
      allow create: if isActiveMember(request.resource.data.projectId)
        && ownDoc('authorId') && request.resource.data.expiresAt > request.time
        && request.resource.data.expiresAt <= request.time + duration.value(24, 'h');
      allow delete: if resource.data.authorId == uid() || isPM();
    }
    match /story_views/{viewId} {
      allow read: if isActiveMember(resource.data.projectId);
      allow create: if uid() in viewId && request.resource.data.uid == uid();
    }

    // gallery_items, tasks, task_history, workers, attendance, material_items,
    // material_movements, daily_logs, daily_reports, site_observations, events:
    // read if isActiveMember(projectId); create/update with role matrix from §4.2;
    // attendance create requires deterministic ID containing uid's project + worker + date
    // and forbids changing (projectId, workerId, date) on update;
    // material_movements are append-only (update/delete denied) and client transaction
    // ensures availableQuantity never goes negative;
    // daily_reports status transition: submit by canManageSite(), approve/reject only isPM().

    match /conversations/{conversationId} {
      allow read: if signedIn() && uid() in resource.data.memberUids
        && (resource.data.type == 'direct' || isActiveMember(resource.data.projectId));
      allow create: if signedIn() && uid() in request.resource.data.memberUids
        && (request.resource.data.type == 'direct'
            || (isActiveMember(request.resource.data.projectId)
                && request.resource.data.memberUids.hasAll(
                   get(/databases/$(database)/documents/projects/$(request.resource.data.projectId)).data.memberUids)));
      allow update: if signedIn() && uid() in resource.data.memberUids
        && (request.resource.data.memberUids == resource.data.memberUids
            || uid() in resource.data.adminUids);
      match /messages/{messageId} {
        allow read: if signedIn() && uid() in get(/databases/$(database)/documents/conversations/$(conversationId)).data.memberUids;
        allow create: if signedIn() && uid() in get(/databases/$(database)/documents/conversations/$(conversationId)).data.memberUids
          && ownDoc('senderId') && validText(request.resource.data.text, 4000);
        allow update: if signedIn() && uid() in resource.data.deliveredTo.keys()
          || uid() in resource.data.readBy.keys(); // delivery/read flags only
        allow delete: if resource.data.senderId == uid();
      }
    }

    match /notifications/{notificationId} {
      allow read, delete: if signedIn() && resource.data.recipientUid == uid();
      allow create: if signedIn()
        && request.resource.data.actorUid == uid()
        && validText(request.resource.data.body, 500)
        && request.resource.data.type in [
             'message','announcement','task_assigned','deadline','attendance_alert',
             'low_stock','comment','reaction','report_submitted','report_reviewed']
        && isActiveMember(request.resource.data.projectId)
        && get(/databases/$(database)/documents/users/$(request.resource.data.recipientUid)).data.active == true;
      allow update: if signedIn() && resource.data.recipientUid == uid()
        && request.resource.data.isRead == true;
    }
    match /fcm_tokens/{tokenId} {
      allow read, write: if signedIn() && uid() in tokenId;
    }
  }
}
```

> **Rules hardening note:** Notification writes by arbitrary members are constrained by type-specific permitted recipients (e.g., task assignment → assigned member; announcement → project admin; report submission → project manager) and reference existence checks implemented in the final `firestore.rules`. Rule unit tests in the Emulator Suite verify deny-by-default for cross-project access, role escalation, negative stock, duplicate attendance, and message spoofing.

### 6.2 Storage Rules (`storage.rules`)

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    function signedIn() { return request.auth != null; }
    function uid() { return request.auth.uid; }
    function isMember(pid) {
      return signedIn() && firestore.get(/databases/(default)/documents/project_members/$(pid + '_' + uid())).data.active == true;
    }
    match /projects/{projectId}/{kind}/{fileName} {
      allow read: if isMember(projectId);
      allow write: if isMember(projectId)
        && ((kind == 'photos' && request.resource.contentType.matches('image/.*')
             && request.resource.size < 15 * 1024 * 1024)
         || (kind == 'stories' && request.resource.contentType.matches('image/.*')
             && request.resource.size < 10 * 1024 * 1024)
         || (kind == 'documents' && (request.resource.contentType == 'application/pdf'
             || request.resource.contentType.matches('image/.*'))
             && request.resource.size < 10 * 1024 * 1024)
         || (kind == 'profiles' && request.auth.uid in fileName
             && request.resource.contentType.matches('image/.*')
             && request.resource.size < 5 * 1024 * 1024)
         || (kind == 'reports' && request.resource.contentType == 'application/pdf'
             && request.resource.size < 15 * 1024 * 1024));
      allow delete: if isMember(projectId)
        && (request.auth.uid in fileName
            || firestore.get(/databases/(default)/documents/users/$(uid())).data.role == 'project_manager');
    }
  }
}
```

Additional security measures: Firebase App Check (free) for App Attest/Play Integrity/web reCAPTCHA; client-side MIME + size validation and image compression; delete Storage objects when their DB record is deleted; never store credentials in source; service-account key for optional push relay lives outside the repository.

---

## 7. Module Designs (Phase Mapping Summary)

### 7.1 Facebook-Inspired Project Community (Phases 07–08)
Chronological feed filtered by project; post types (progress, announcement, task, workforce, material); image attachments; pull-to-refresh + Firestore real-time listener with cursor pagination; create/edit/delete authorized posts; like/unlike/reactions (`like`, `celebrate`, `support`) with transactional counts; comments + nested replies; relative timestamps; interaction notifications.

### 7.2 Instagram-Inspired Visual Progress (Phases 09–10)
**Stories:** compressed photo + caption upload to `stories/`, 24-hour `expiresAt`, circular story rings grouped by author, full-screen auto-advancing viewer with tap/swipe navigation, timestamp + viewer list, TTL/free expiry query. **Gallery:** multi-image uploads with captions/categories, date & category filters, before/after pairs via `pairId`, progress timeline, full-screen viewer, member-authorized download, edit/delete with orphan cleanup.

### 7.3 WhatsApp-Inspired Team Communication (Phases 16–18)
**Direct messages:** deterministic `dm_{uidA}_{uidB}` conversation, no duplicates, text + media/documents, timestamps, `deliveredTo`/`readBy` maps, online/last-seen presence (throttled), unread counts, delete-for-me, real-time Firestore snapshots. **Group chat:** PM/supervisor create group for a project, add/remove members restricted to project members, admin controls, group photo, announcements, conversation search, member list. **Media/documents:** validated image/PDF upload with progress indicator, file name/size/timestamp, preview, download, secure Storage rules.

### 7.4 Construction Management (Phases 11–15, 21, 23)
Projects CRUD + archive + team assignment + progress percentage; Kanban task board with deadlines, priority, assignees, percent complete, photos, history, overdue badges; worker registry + daily attendance with deterministic duplicate prevention, check-in/out, project/date summaries and statistics; material inventory with append-only movement ledger (incoming/consumption), low-stock alerts, no negative stock; central daily site log (draft/edit/submit/validate/cloud sync) capturing completed, ongoing, pending work, attendance, materials, photos, challenges, delays, remarks; monthly/weekly calendar combining deadlines, milestones, attendance, log dates and events; analytics dashboard calculating KPIs and weekly/monthly/project comparison charts from real records only.

### 7.5 Automatic Daily Report Generation (Phase 22 — Core Feature)
`ReportAggregator` reads **only persisted records** for `(projectId, reportDate)`:
- Tasks with `status == completed`, `in_progress`, `pending`/`blocked` from that date's logs and task history
- `attendance/{projectId}_*_{date}` → present/absent/half-day totals
- `material_movements` with `type == consumption` on that date → quantities + units
- `gallery_items` / `daily_logs.photoPaths` on that date → photo thumbnails
- Project details, progress %, `daily_logs.challenges`, `delays`, `supervisorRemarks`

Produces the 12 required sections: (1) project details, (2) reporting date, (3) daily work summary, (4) completed activities, (5) ongoing activities, (6) pending activities, (7) workforce summary, (8) material consumption summary, (9) construction photographs, (10) project progress, (11) problems and delays, (12) supervisor remarks. **Never fabricates missing information** — absent data renders "No records saved for this date". Supports preview, authorized editing of remarks/summary before submission, PDF generation/download/share (`pdf` + `printing`), history, submission, and PM approval status (`draft → submitted → approved/rejected`).

### 7.6 Notifications, Search, Dashboard (Phases 19, 20, 23)
In-app notifications for messages, announcements, task assignments, deadlines, attendance alerts, low stock, comments/reactions, report submission/approval; read/unread + history + preferences; FCM client registration for push where relay configured. Unified global search over projects, members, posts, messages, tasks, materials, daily logs and reports with category/date/project filters, recent searches, empty states, permission-filtered queries. Interactive charts via `fl_chart` with date-based filters, all values derived from actual records.

---

## 8. Testing Strategy

| Level | Scope | Tools / Approach |
|---|---|---|
| **Unit** | Domain rules: inventory math & negative-stock prevention, attendance duplicate keys, report aggregation (no fabrication), validators, date utils, DTO mappers | `flutter test`, fake repositories (`test/helpers/`) |
| **Widget** | Auth gate/forms validation, responsive shell & 5 destinations, feed/post interactions, Kanban, chat bubbles, stories viewer, gallery, report preview, empty/loading/error states | `flutter_test`, `mocktail` or hand-written fakes |
| **Security rules** | Cross-project isolation, role escalation denial, membership enforcement, attachment size/type, message spoofing, report approval role | **Firebase Emulator Suite** (`firebase emulators:start --only firestore,storage`) + `@firebase/rules-unit-testing` / `firebase_rules` Dart package; real rules tested, never assumed |
| **Sync/offline** | Outbox queue, retry/backoff, cache reads, conflict policy, deterministic IDs | Emulator + in-memory fake connectivity |
| **Manual / smoke** | Auth → join project → post/react/comment → story → gallery → task → attendance → material → daily log → auto PDF report → PM approval → chat → search → calendar → analytics | `flutter run -d chrome --web-port=8080` + Android run; screenshots captured from real Chrome |
| **Quality gates** | `flutter analyze` (0 errors/warnings), `flutter test` (all pass), `flutter build apk --release`, `flutter build appbundle --release`, `flutter build web` | Real command output pasted; never fabricate results |

---

## 9. Phase-by-Phase Delivery Plan (01 → 25, Exact Order)

| Phase | Deliverable | Firebase / Key Files | Verification | Screenshot |
|---:|---|---|---|---|
| **01** | Repository audit + assessment (DONE) | `PROMPT.md`, `CHANGELOG.md`, existing `lib/` | Tool table, git status, real `flutter analyze` output | — |
| **02** | This implementation plan | `IMPLEMENTATION_PLAN.md` | Approval gate | — |
| **03** | Flutter foundation: platform scaffolds (`android`, `web`), `firebase_bootstrap`, constants/utils/image compressor, light/dark theme audit, reusable widgets, loading/empty/error | `main.dart`, `core/`, `firebase/` | `flutter analyze`, `flutter test` | — |
| **04** | Main navigation: 5 destinations (Home, Projects, Activity, Messages, Profile), responsive bottom nav/rail, contextual create FAB, active states, smooth transitions | `ui/navigation/`, `app_shell.dart` | analyze + shell widget test | `assets/screenshots/01-navigation-home.png` |
| **05** | Auth: welcome, register, login, forgot/reset password, profile creation, photo upload, role selection, persistent sessions, logout | `firebase_auth`, `auth/` | analyze + auth widget tests | `02-auth-welcome.png` |
| **06** | Profiles & teams: cover/profile photos, designation/contact, assigned projects, profile edit, team invitations, member management + RBAC | `users`, `project_members` | analyze + rules tests | — |
| **07** | Project activity feed: chronological posts, type filters, project filter, refresh, real-time sync | `posts`, `feed/` | analyze + widget test | `03-project-activity-feed.png` |
| **08** | Posts & interactions: create/edit/delete, likes/reactions, comments/replies, counts, timestamps, interaction notifications | `post_reactions`, `comments`, `notifications` | analyze + unit/widget tests | — |
| **09** | Construction stories: upload, circular indicators, full-screen viewer, navigation, timestamps, viewer info, 24h expiry | `stories`, `story_views`, `stories/` | analyze + widget test | `04-stories-viewer.png` |
| **10** | Photo gallery: multi-upload, captions, categories, date filter, before/after, timeline, full-screen, authorized download, edit/delete | `gallery_items`, `gallery/` | analyze + Storage rules test | — |
| **11** | Project management: create/edit, location/dates/manager/team, status, overview, progress %, archiving | `projects`, `project_members`, `projects/` | analyze + repository tests | `05-projects-management.png` |
| **12** | Task management: CRUD, assignees, deadlines, priority, status, photos, %, overdue, history, Kanban board | `tasks`, `task_history`, `tasks/` | analyze + tests | `06-tasks-kanban.png` |
| **13** | Workforce attendance: worker registry, daily present/absent, check-in/out, summaries, history, stats, duplicate prevention | `workers`, `attendance`, `workforce/` | analyze + duplicate-key test | — |
| **14** | Material inventory: items/categories/units, incoming/consumption ledger, remaining stock, low-stock alerts, usage history, no negative stock | `material_items`, `material_movements`, `materials/` | analyze + inventory rule tests | `07-materials-inventory.png` |
| **15** | Daily site logging: project/date, completed/ongoing/pending, attendance, material consumption, photos, challenges, delays, remarks, drafts, validation, submission, cloud sync | `daily_logs`, `daily_logs/` | analyze + aggregation tests | — |
| **16** | Individual messaging: 1:1, text, timestamps, sent/delivered/read, online status, history, unread counts, deletion, real-time | `conversations`, `messages`, `chat/` | analyze + widget test | `08-individual-messaging.png` |
| **17** | Project group chat: create groups, add/remove members, admins, group photo, announcements, unread, search, member info, project-member restriction | `conversations`, `chat/` | analyze + rules tests | — |
| **18** | Media & document sharing: photo/PDF/doc upload, progress, previews, downloads, names/sizes/timestamps, type/size/permission validation | `firebase_media_service.dart`, Storage rules | analyze + Storage rules tests | — |
| **19** | Notification system: message/announcement/task/deadline/attendance/low-stock/reaction/report alerts, read/unread, history, preferences, FCM client + documented relay | `notifications`, `fcm_tokens`, `fcm_service.dart` | analyze + tests | — |
| **20** | Global search: projects, members, posts, messages, tasks, materials, reports/logs; category/date/project filters, recent searches, empty results, permission-scoped | `search/global_search_screen.dart` | analyze + widget test | — |
| **21** | Project calendar: monthly/weekly, deadlines, milestones, attendance, log dates, upcoming, overdue indicators, event create/edit | `events`, `calendar/` | analyze + tests | `09-project-calendar.png` |
| **22** | **Automatic daily report generation**: 12 sections from real records, preview/edit, PDF download/share, history, submission, PM approval | `report_aggregator.dart`, `daily_report_pdf_service.dart`, `reports/` | analyze + report aggregator + PDF tests | `10-daily-report-pdf.png` |
| **23** | Advanced dashboard & analytics: active projects, completion %, attendance, materials, task counts, delayed projects, report status, weekly/monthly charts, comparisons, date filters | `fl_chart`, `analytics_controller.dart` | analyze + chart/data tests | `11-dashboard-analytics.png` |
| **24** | Complete cloud integration & testing: rules emulator tests, sync/offline handling, auth/permissions, data isolation, real-time chat/feed, media, calculations, reports, notifications, search, legacy local data upload, `flutter analyze`, `flutter test`, Android/Web compatibility | `test/`, `firestore.rules`, `storage.rules`, `sync_engine.dart` | real analyze/test + emulator results | — |
| **25** | Final polish & release: every screen/button/form/theme/layout/accessibility audit, APK + AAB + Web production build, screenshots in `assets/screenshots/`, updated `README.md`/`CHANGELOG.md`, installation + user docs, keylogger check, final report | `apk/`, `assets/screenshots/`, docs | real builds + checklists | final screenshot if needed |

### 9.1 Template Workflow Alignment

- **Step 1 (audit)** = Phase 01; **Step 2 (plan)** = Phase 02; **Step 3 (structure + first push)** = Phases 03–04; **Step 4 (incremental build)** = Phases 05–23; **Step 5 (release)** = Phases 24–25.
- Each phase is one or more commit-ready checkpoints with `analyze`/`test` and real screenshot at UI phases (10+ real Chrome screenshots; template minimum 5–6 exceeded).
- Each checkpoint = 2 commits (change + `docs(changelog)` referencing the screenshot and actual test output) → easily ≥ 20 genuine commits. No padded/no-op commits.
- **Approval gate between every phase:** show changed files + real test results → ask "Commit these files?" → wait for approval → next phase.

---

## 10. Risks & Open Questions

| Risk / Open Question | Mitigation / Decision Needed |
|---|---|
| **Firebase project credentials not yet provided** | Phase 03 will wire `--dart-define` loading; real Spark config values must be supplied by user for live testing. Until then, emulator + fakes + local SQLite keep tests runnable. |
| **FCM targeted push without Cloud Functions** | Documented Spark limitation: in-app Firestore notifications work free; push requires optional external free-tier relay. Confirm whether to include relay setup docs/scripts (outside app, no secrets in repo). |
| **Storage bucket region/quota** | Choose `us-central1` `*.firebasestorage.app`; enforce compression + size limits; monitor 5K uploads/month and 1 GiB Firestore. |
| **Web build with sqflite/path_provider/dart:io** | Existing local code uses `dart:io`; Phase 24 will add web-compatible adapters (`sqflite_common_ffi_web` or shared_preferences/file fallback) so Web production build genuinely succeeds — no fabricated web compatibility. |
| **Flutter 3.50.4 deprecation infos (89)** | Baseline has 0 errors/0 warnings; fix deprecated APIs opportunistically per phase without blanket migration; target 0 errors/warnings at each phase. |
| **Rule complexity vs quota** | `get()` in rules costs reads; keep membership docs small and denormalize `memberUids` array on `projects` where safe; validate cost in emulator tests. |
| **No `adb` on PATH** | Android runtime verification requires Android SDK platform-tools; Phase 24 will report actual availability and use `flutter build apk/appbundle` plus Chrome/Web verification. |

---

## 11. Approval Gate

**Phase 02 plan is complete.** No application features have been implemented.  
**Awaiting your explicit approval to proceed to Phase 03**, plus the Spark project configuration values (or confirmation to develop against the Firebase Emulator Suite until provided).

Commit checkpoint: `IMPLEMENTATION_PLAN.md` is the only file changed in Phase 02. **Commit these files?** *(Suggested: `docs(plan): define Firebase Spark cloud architecture for SiteSupervisor`)* — I will not stage or commit without your reply.
