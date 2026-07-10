# Tasks: Data Backup

**Input**: Design documents from `specs/001-data-backup/`

**Prerequisites**: [plan.md](./plan.md), [spec.md](./spec.md), [research.md](./research.md), [data-model.md](./data-model.md), [contracts/](./contracts/), [quickstart.md](./quickstart.md)

**Tests**: Included because the implementation plan's constitution check requires focused model/service tests and quickstart validation.

**Organization**: Tasks are grouped by user story so each story can be implemented and validated as an independent increment.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel with nearby tasks because it touches different files and does not depend on incomplete work.
- **[Story]**: User-story label for story phases only.
- Every task includes an exact file path.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the feature files and register the new backup package surface.

- [X] T001 Create `Dayflow/Dayflow/Core/Backup/` and empty source files `Dayflow/Dayflow/Core/Backup/DayflowTextBackupModels.swift`, `Dayflow/Dayflow/Core/Backup/DayflowTextBackupService.swift`, and `Dayflow/Dayflow/Core/Backup/DayflowTextBackupValidator.swift`
- [X] T002 Create `Dayflow/Dayflow/Views/UI/Settings/DataBackupSettingsViewModel.swift` for backup-specific Settings state
- [X] T003 Add planned source and test file references for the backup feature to `Dayflow/Dayflow.xcodeproj/project.pbxproj`
- [X] T004 [P] Register `.dayflowbackup` as the Dayflow text backup document type in `Dayflow/Dayflow/Info.plist`
- [X] T005 [P] Create reusable backup test fixture helpers in `Dayflow/DayflowTests/DayflowTextBackupTestFixtures.swift`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Shared models, validation, and storage seams required before user-story work.

**CRITICAL**: No user story work should begin until this phase is complete.

- [X] T006 Define `TextBackupPackage`, `BackupDateRange`, `BackupRecordCounts`, backed-up record structs, `ImportPreview`, `ImportResult`, and `ImportConflict` in `Dayflow/Dayflow/Core/Backup/DayflowTextBackupModels.swift`
- [X] T007 Implement backup constants, validation errors, supported schema version, date parsing helpers, and text-only media exclusion checks in `Dayflow/Dayflow/Core/Backup/DayflowTextBackupValidator.swift`
- [X] T008 Implement shared date-range, count, encoding, and decoding helper methods in `Dayflow/Dayflow/Core/Backup/DayflowTextBackupService.swift`
- [X] T009 Create the GRDB data-backup storage extension shell with export/import DTO conversion helpers in `Dayflow/Dayflow/Core/Recording/StorageManager+DataBackup.swift`
- [X] T010 Add fixture builders for timeline cards, journal entries, daily standups, valid packages, invalid packages, and media-linked source records in `Dayflow/DayflowTests/DayflowTextBackupTestFixtures.swift`

**Checkpoint**: Foundation ready - user story implementation can now begin.

---

## Phase 3: User Story 1 - Export Text Backup (Priority: P1) MVP

**Goal**: Users can export a portable, text-only `.dayflowbackup` file for all records or a selected Dayflow date range.

**Independent Test**: Export a range containing timeline text records with media links and confirm the generated backup includes dates/text/counts but no video, screenshot, recording, thumbnail, or timelapse file contents.

### Tests for User Story 1

- [X] T011 [P] [US1] Add export package format, count, date-range, and media-exclusion tests in `Dayflow/DayflowTests/DayflowTextBackupServiceTests.swift`
- [X] T012 [P] [US1] Add storage date-range export query tests for timeline cards, journal entries, and daily standups in `Dayflow/DayflowTests/StorageManagerDataBackupTests.swift`

### Implementation for User Story 1

- [X] T013 [US1] Implement date-range export queries for timeline cards, journal entries, and daily standups in `Dayflow/Dayflow/Core/Recording/StorageManager+DataBackup.swift`
- [X] T014 [US1] Implement text-only backup package building and JSON file writing in `Dayflow/Dayflow/Core/Backup/DayflowTextBackupService.swift`
- [X] T015 [US1] Implement export date scope, loading state, save panel handling, empty-range handling, and completion/error messages in `Dayflow/Dayflow/Views/UI/Settings/DataBackupSettingsViewModel.swift`
- [X] T016 [US1] Add "Export text backup" controls and status output to the existing Export tab in `Dayflow/Dayflow/Views/UI/Settings/SettingsDataTabView.swift`
- [X] T017 [US1] Capture export analytics with aggregate counts only and no text content or file paths in `Dayflow/Dayflow/Views/UI/Settings/DataBackupSettingsViewModel.swift`
- [X] T018 [US1] Validate Quickstart Scenarios 1 and 2 and record any required doc corrections in `specs/001-data-backup/quickstart.md`

**Checkpoint**: User Story 1 works independently as the MVP export path.

---

## Phase 4: User Story 2 - Import Backup On Another Machine (Priority: P2)

**Goal**: Users can import a valid text backup into an empty or fresh Dayflow profile and recover the original dates and readable text.

**Independent Test**: Import a valid `.dayflowbackup` into an empty test store and verify timeline cards, journal entries, and daily standups appear under their original dates with matching text and no media requirements.

### Tests for User Story 2

- [X] T019 [P] [US2] Add valid backup decode and empty-profile import service tests in `Dayflow/DayflowTests/DayflowTextBackupServiceTests.swift`
- [X] T020 [P] [US2] Add transactional import tests for inserting timeline cards, journal entries, and daily standups into an empty store in `Dayflow/DayflowTests/StorageManagerDataBackupTests.swift`

### Implementation for User Story 2

- [X] T021 [US2] Implement `.dayflowbackup` JSON decoding and package-level schema validation in `Dayflow/Dayflow/Core/Backup/DayflowTextBackupValidator.swift`
- [X] T022 [US2] Implement transactional insert methods for new timeline cards, journal entries, and daily standups in `Dayflow/Dayflow/Core/Recording/StorageManager+DataBackup.swift`
- [X] T023 [US2] Implement import orchestration for valid backups into empty profiles in `Dayflow/Dayflow/Core/Backup/DayflowTextBackupService.swift`
- [X] T024 [US2] Add import file picker state, selected file loading, and import result handling in `Dayflow/Dayflow/Views/UI/Settings/DataBackupSettingsViewModel.swift`
- [X] T025 [US2] Add "Import backup" action and success/failure result summary to the Export tab in `Dayflow/Dayflow/Views/UI/Settings/SettingsDataTabView.swift`
- [X] T026 [US2] Validate Quickstart Scenario 3 and record any required doc corrections in `specs/001-data-backup/quickstart.md`

**Checkpoint**: User Stories 1 and 2 support export followed by import into a clean profile.

---

## Phase 5: User Story 3 - Review Import Safety (Priority: P3)

**Goal**: Users can preview import impact, avoid silent overwrites, and see clear results for duplicates, conflicts, invalid files, and canceled imports.

**Independent Test**: Import the same backup twice and import an invalid backup; confirm local records are preserved, duplicates/conflicts are reported, invalid files are rejected, and canceled previews make no changes.

### Tests for User Story 3

- [X] T027 [P] [US3] Add duplicate, overlap, preserve-local, and invalid-package conflict tests in `Dayflow/DayflowTests/DayflowTextBackupConflictTests.swift`
- [X] T028 [P] [US3] Add preview, cancel, confirm, loading-state, and failure-message view model tests in `Dayflow/DayflowTests/DataBackupSettingsViewModelTests.swift`

### Implementation for User Story 3

- [X] T029 [US3] Implement exact duplicate and overlapping-record conflict detection in `Dayflow/Dayflow/Core/Recording/StorageManager+DataBackup.swift`
- [X] T030 [US3] Extend import preview generation and preserve-local result mapping in `Dayflow/Dayflow/Core/Backup/DayflowTextBackupService.swift`
- [X] T031 [US3] Add import preview, cancel, confirm, conflict summary, and failed-import no-write state transitions in `Dayflow/Dayflow/Views/UI/Settings/DataBackupSettingsViewModel.swift`
- [X] T032 [US3] Add import preview and confirmation sheet UI to `Dayflow/Dayflow/Views/UI/Settings/SettingsDataTabView.swift`
- [X] T033 [US3] Reject corrupt, unsupported, incomplete, non-text-only, or media-including backup packages before writes in `Dayflow/Dayflow/Core/Backup/DayflowTextBackupValidator.swift`
- [X] T034 [US3] Add required safety messages and aggregate import analytics without text content or file paths in `Dayflow/Dayflow/Views/UI/Settings/DataBackupSettingsViewModel.swift`
- [X] T035 [US3] Validate Quickstart Scenarios 4 and 5 and record any required doc corrections in `specs/001-data-backup/quickstart.md`

**Checkpoint**: All user stories are independently functional and the import path is safe for existing local data.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Final documentation, validation, and release-readiness cleanup.

- [X] T036 [P] Document new backup analytics events and privacy constraints in `Dayflow/Dayflow/AnalyticsEventDictionary.md`
- [X] T037 [P] Update data portability wording in `README.md` to distinguish Markdown export, text backup, and media exclusion
- [X] T038 Run focused XCTest validation with `xcodebuild test -project Dayflow/Dayflow.xcodeproj -scheme Dayflow -destination 'platform=macOS'` for `Dayflow/Dayflow.xcodeproj`
- [X] T039 Run all manual validation scenarios from `specs/001-data-backup/quickstart.md`
- [X] T040 Verify a real `.dayflowbackup` output against the media-exclusion rules in `specs/001-data-backup/contracts/text-backup-file-format.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- Setup (Phase 1): no dependencies.
- Foundational (Phase 2): depends on Setup; blocks all user stories.
- User Story 1 (Phase 3): depends on Foundational; recommended MVP.
- User Story 2 (Phase 4): depends on Foundational and can be service-tested independently, but product validation is most useful after US1 creates a package.
- User Story 3 (Phase 5): depends on US2 import foundations.
- Polish (Phase 6): depends on all desired user stories.

### User Story Dependencies

- US1 Export Text Backup: no dependency on other user stories after Phase 2.
- US2 Import Backup On Another Machine: no dependency on US3 after Phase 2, but can reuse US1-generated fixtures and files.
- US3 Review Import Safety: depends on US2 import path and storage writes.

### Within Each User Story

- Write XCTest tasks before implementation tasks.
- Storage query/write tasks before service orchestration tasks.
- Service orchestration before view model behavior.
- View model behavior before SwiftUI wiring.
- Quickstart scenario validation after the story's UI and service tasks.

## Parallel Opportunities

- T004 and T005 can run in parallel after T001-T003 planning decisions are understood.
- T011 and T012 can run in parallel because they test separate service and storage files.
- T019 and T020 can run in parallel because they test separate service and storage concerns.
- T027 and T028 can run in parallel because they cover conflict/storage behavior and view-model behavior in separate files.
- T036 and T037 can run in parallel after all user stories are complete.

## Parallel Example: User Story 1

```text
Task: "Add export package format, count, date-range, and media-exclusion tests in Dayflow/DayflowTests/DayflowTextBackupServiceTests.swift"
Task: "Add storage date-range export query tests for timeline cards, journal entries, and daily standups in Dayflow/DayflowTests/StorageManagerDataBackupTests.swift"
```

## Parallel Example: User Story 2

```text
Task: "Add valid backup decode and empty-profile import service tests in Dayflow/DayflowTests/DayflowTextBackupServiceTests.swift"
Task: "Add transactional import tests for inserting timeline cards, journal entries, and daily standups into an empty store in Dayflow/DayflowTests/StorageManagerDataBackupTests.swift"
```

## Parallel Example: User Story 3

```text
Task: "Add duplicate, overlap, preserve-local, and invalid-package conflict tests in Dayflow/DayflowTests/DayflowTextBackupConflictTests.swift"
Task: "Add preview, cancel, confirm, loading-state, and failure-message view model tests in Dayflow/DayflowTests/DataBackupSettingsViewModelTests.swift"
```

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1 and Phase 2.
2. Complete Phase 3 for text-only export.
3. Validate Quickstart Scenarios 1 and 2.
4. Stop and demo a `.dayflowbackup` file that contains dates/text and no media.

### Incremental Delivery

1. Deliver US1 export.
2. Add US2 import into a clean profile.
3. Add US3 preview, conflict handling, invalid-file rejection, and no-write safety.
4. Finish Polish tasks and run full quickstart validation.

### Parallel Team Strategy

1. Team completes Setup and Foundational phases together.
2. One engineer works US1 export service/UI while another prepares US2 import tests and storage import behavior.
3. A third engineer can start US3 conflict/view-model tests after the import model and result types are stable.

## Notes

- Keep the user-facing backup artifact separate from internal SQLite recovery backups in `StorageManager+Maintenance.swift`.
- Do not include or copy videos, screenshots, recordings, thumbnails, timelapses, or media path payloads in `.dayflowbackup` output.
- Do not log backed-up text content or user-selected file paths to analytics.
- Preserve Dayflow date strings from the source package; do not recompute imported days from the destination machine timezone.
- Preserve existing local records by default when duplicates or conflicts are detected.
