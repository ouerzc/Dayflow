# Quickstart: Data Backup Validation

## Prerequisites

- macOS with Xcode installed.
- Dayflow project opened from repository root.
- Scheme: `Dayflow`.
- Existing local Dayflow profile with at least one day containing timeline card text. Journal and standup records improve coverage but are not required for the first smoke test.

## Build And Test Command

Run focused tests after implementation:

```bash
xcodebuild test -project Dayflow/Dayflow.xcodeproj -scheme Dayflow -destination 'platform=macOS'
```

If Xcode needs an explicit DerivedData location in a sandboxed environment:

```bash
xcodebuild test -project Dayflow/Dayflow.xcodeproj -scheme Dayflow -destination 'platform=macOS' -derivedDataPath /tmp/dayflow-derived-data
```

## Scenario 1: Export Text Backup

1. Launch Dayflow.
2. Open Settings > Export.
3. Choose a date range that contains timeline text records.
4. Select "Export text backup".
5. Save the file.

Expected outcome:

- A `.dayflowbackup` file is created.
- Completion summary shows the date range and text record count.
- Completion summary states videos and screenshots were excluded.
- Opening the file as text shows package metadata and text record arrays, not media file bytes.

## Scenario 2: Export Empty Range

1. Open Settings > Export.
2. Choose a date range with no timeline, journal, or daily standup text records.
3. Select "Export text backup".

Expected outcome:

- The app reports no text records found.
- No misleading empty backup is produced.

## Scenario 3: Import Into Empty Or Fresh Profile

1. Move the exported `.dayflowbackup` to another Mac or a clean Dayflow profile.
2. Launch Dayflow.
3. Open Settings > Export.
4. Select "Import backup".
5. Choose the backup file.
6. Review the preview and confirm import.

Expected outcome:

- Preview shows package date range and text record counts.
- Import completes without requiring original videos or screenshots.
- Imported records appear under their original Dayflow dates.
- Timeline card titles, summaries, categories, and journal/standup text match the source backup.

## Scenario 4: Import Duplicate Records

1. Import the same backup into the same profile twice.
2. Confirm the second import after preview.

Expected outcome:

- Preview reports duplicates or conflicts.
- Existing records are preserved.
- Result summary reports skipped records.
- No duplicate timeline cards or overwritten journal/standup entries are created.

## Scenario 5: Invalid Backup

1. Create a plain text file or corrupt a `.dayflowbackup` file.
2. Try to import it from Settings > Export.

Expected outcome:

- The app rejects the file before writing.
- The app shows a clear invalid-backup message.
- Existing local Dayflow records are unchanged.

## Validation Notes

- Use [data-model.md](./data-model.md) for expected record entities.
- Use [contracts/text-backup-file-format.md](./contracts/text-backup-file-format.md) for package validation.
- Use [contracts/data-backup-ui-flow.md](./contracts/data-backup-ui-flow.md) for user-visible flow requirements.

## Implementation Validation Record

Validated on 2026-07-08 during implementation:

- Scenarios 1 and 2 are covered by `DayflowTextBackupServiceTests.testExportPackageEncodesCountsDateRangeAndExcludesMedia()` and `DataBackupSettingsViewModelTests.testExportEmptyRangeShowsNoRecordsMessage()`.
- Scenario 3 is covered by `DayflowTextBackupServiceTests.testPreviewAndImportValidBackupIntoEmptyStore()` and `StorageManagerDataBackupTests.testTransactionalImportInsertsTimelineJournalAndStandup()`.
- Scenarios 4 and 5 are covered by `DayflowTextBackupConflictTests.testImportingSamePackageTwiceSkipsExactDuplicates()`, `DayflowTextBackupConflictTests.testSameIdentityDifferentContentPreservesLocalRecord()`, and `DayflowTextBackupConflictTests.testCorruptOrMediaIncludingPackagesAreRejectedBeforeWrites()`.
- Focused unit validation command: `xcodebuild test -project Dayflow/Dayflow.xcodeproj -scheme Dayflow -destination 'platform=macOS' -derivedDataPath /tmp/dayflow-derived-data CODE_SIGNING_ALLOWED=NO -only-testing:DayflowTests`.

No quickstart corrections were required.
