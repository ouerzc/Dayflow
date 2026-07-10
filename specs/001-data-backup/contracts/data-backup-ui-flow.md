# Contract: Data Backup UI Flow

## Location

The feature appears in Settings > Export alongside the existing Markdown timeline export.

## Export Text Backup Flow

1. User opens Settings > Export.
2. User chooses a date range or selects all available text records.
3. User selects "Export text backup".
4. The app gathers timeline cards, journal entries, and daily standups for the selected scope.
5. If no text records are available, the app shows "No text records to back up" and writes no file.
6. The app opens a save panel with a `.dayflowbackup` default file name.
7. After save succeeds, the app shows:
   - date range
   - total text records exported
   - timeline/journal/standup counts
   - confirmation that videos and screenshots were excluded

## Import Backup Flow

1. User opens Settings > Export.
2. User selects "Import backup".
3. The app opens a file picker for `.dayflowbackup` files.
4. The app validates the selected package before writing.
5. If validation fails, the app shows a clear error and no local records change.
6. If validation succeeds, the app shows an import preview:
   - package creation date
   - package date range
   - total text records
   - records to add
   - duplicates to skip
   - conflicts to skip
   - text-only media exclusion notice
7. User confirms import or cancels.
8. Canceling makes no changes.
9. Confirming applies the import and shows a result summary:
   - records added
   - duplicates skipped
   - conflicts skipped
   - imported date range
   - any unsupported items

## Required User-Visible Messages

- Export with no records: "No text records found for this range."
- Export success: "Exported {count} text records from {startDay} to {endDay}. Videos and screenshots were not included."
- Import invalid file: "This is not a valid Dayflow text backup."
- Import text-only notice: "This backup restores dates and text only. Videos and screenshots are not included."
- Conflict notice: "Some local records already exist and were preserved."
- Failed import safety: "Import failed. Your existing Dayflow data was not changed."

## Accessibility And Interaction Requirements

- Export and import actions must remain keyboard accessible.
- Loading states must prevent duplicate export/import submissions.
- Preview and result summaries must be readable without opening the backup file.
- The import preview must provide an explicit cancel path.

## Analytics Boundary

Product analytics may record aggregate counts and success/failure states, but must not record backed-up text content or file paths.
