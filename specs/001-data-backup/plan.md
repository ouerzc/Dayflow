# Implementation Plan: Data Backup

**Branch**: `main` | **Date**: 2026-07-08 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/001-data-backup/spec.md`

## Summary

Add a user-facing text backup and restore workflow for Dayflow so a user can move dated text records between Macs without including videos, screenshots, recordings, thumbnails, or other media assets. The design uses a versioned text-only backup package, a preview-before-import flow, and transactional import behavior that preserves existing local data when conflicts are detected.

## Technical Context

**Language/Version**: Swift 5.0 project setting, macOS app target 14.0+

**Primary Dependencies**: SwiftUI, AppKit, Foundation, UniformTypeIdentifiers, GRDB, XCTest

**Storage**: GRDB-backed SQLite database at Application Support/Dayflow plus user-selected backup files written through macOS save/open panels

**Testing**: XCTest target `DayflowTests`, manual macOS app validation through Settings > Export, and file-format fixture validation

**Target Platform**: macOS desktop app

**Project Type**: Local-first macOS desktop application

**Performance Goals**: Export a 30-day text backup in under 2 minutes; import a valid 30-day text backup in under 5 minutes; failed imports leave existing data unchanged

**Constraints**: Offline capable, no account required, text-only package, no media files or media file contents, preserve Dayflow date boundaries, avoid silent overwrite of local records, reject invalid backups before writing

**Scale/Scope**: Personal local migration for all user-visible dated text records in the local Dayflow database, with validation centered on 30-day backups and graceful behavior for larger local histories

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

Project constitution is still the generated placeholder and contains no enforceable project-specific principles. Gate status is PASS with the following feature-level constraints carried forward from the specification:

- Local-first and offline: backup export/import must not require a network service or account.
- Text-only: generated packages must exclude media file bytes and media-only resources.
- Data safety: import must preview changes and reject invalid packages without changing existing local data.
- Testability: export/import behavior must be covered by focused model/service tests plus a manual app validation guide.

Post-design re-check: PASS. Phase 0 and Phase 1 artifacts keep the design local, text-only, previewed before import, and testable without implementation-specific hidden assumptions.

## Project Structure

### Documentation (this feature)

```text
specs/001-data-backup/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── text-backup-file-format.md
│   └── data-backup-ui-flow.md
└── tasks.md
```

### Source Code (repository root)

```text
Dayflow/Dayflow/
├── Core/
│   ├── Backup/
│   │   ├── DayflowTextBackupModels.swift
│   │   ├── DayflowTextBackupService.swift
│   │   └── DayflowTextBackupValidator.swift
│   └── Recording/
│       └── StorageManager+DataBackup.swift
└── Views/
    └── UI/
        └── Settings/
            ├── DataBackupSettingsViewModel.swift
            └── SettingsDataTabView.swift

Dayflow/DayflowTests/
├── DayflowTextBackupTestFixtures.swift
├── DayflowTextBackupServiceTests.swift
├── StorageManagerDataBackupTests.swift
├── DayflowTextBackupConflictTests.swift
└── DataBackupSettingsViewModelTests.swift
```

**Structure Decision**: Keep file-format and orchestration logic in a new `Core/Backup` area so it does not blur the existing recording and database maintenance responsibilities. Add a narrow `StorageManager+DataBackup.swift` extension for the required GRDB reads and transactional import writes. Surface the feature in the existing Settings > Export tab, backed by a dedicated data backup view model instead of further expanding `OtherSettingsViewModel`.

## Phase 0: Research

Research decisions are captured in [research.md](./research.md). All technical unknowns from the context are resolved:

- Backup package format
- Exact v1 data scope
- Import identity and conflict behavior
- Date preservation strategy
- UI integration point
- Failure atomicity and validation approach

## Phase 1: Design & Contracts

Design artifacts are complete:

- [data-model.md](./data-model.md)
- [contracts/text-backup-file-format.md](./contracts/text-backup-file-format.md)
- [contracts/data-backup-ui-flow.md](./contracts/data-backup-ui-flow.md)
- [quickstart.md](./quickstart.md)

Agent context update is handled by `.specify/extensions/agent-context/scripts/bash/update-agent-context.sh specs/001-data-backup/plan.md`.

## Complexity Tracking

No constitution violations or complexity exceptions are required.
