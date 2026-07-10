# Data Model: Data Backup

## TextBackupPackage

Represents one user-created Dayflow text backup file.

**Fields**

- `format`: constant identifier for Dayflow text backup packages.
- `schemaVersion`: positive integer used for validation and forward compatibility.
- `createdAt`: package creation timestamp.
- `appVersion`: Dayflow app version that created the package, when available.
- `backupScope`: fixed value `text-only`.
- `mediaIncluded`: fixed value `false`.
- `dateRange`: `BackupDateRange`.
- `counts`: `BackupRecordCounts`.
- `timelineCards`: list of `BackedUpTimelineCard`.
- `journalEntries`: list of `BackedUpJournalEntry`.
- `dailyStandups`: list of `BackedUpDailyStandup`.

**Validation Rules**

- `format` must identify a Dayflow text backup.
- `schemaVersion` must be supported by the importer.
- `backupScope` must be `text-only`.
- `mediaIncluded` must be `false`.
- Counts must match the number of records in the package.
- At least one backed-up text record must be present for a successful export.

## BackupDateRange

Represents the Dayflow date range covered by a package.

**Fields**

- `startDay`: first included Dayflow date in `yyyy-MM-dd` form.
- `endDay`: last included Dayflow date in `yyyy-MM-dd` form.
- `dayCount`: number of Dayflow dates included.

**Validation Rules**

- `startDay` and `endDay` must be valid date strings.
- `startDay` must be on or before `endDay`.
- `dayCount` must be greater than zero.

## BackupRecordCounts

Summarizes package contents for preview and completion messages.

**Fields**

- `timelineCardCount`
- `journalEntryCount`
- `dailyStandupCount`
- `totalTextRecordCount`

**Validation Rules**

- All counts must be zero or positive.
- `totalTextRecordCount` must equal the sum of typed record counts.

## BackedUpTimelineCard

Represents a recoverable timeline activity card without media.

**Fields**

- `sourceRecordId`: optional source database identifier for traceability only, not reused as the destination ID.
- `day`: Dayflow date string.
- `startTimestamp`: display start time.
- `endTimestamp`: display end time.
- `startTs`: optional Unix timestamp from the source record.
- `endTs`: optional Unix timestamp from the source record.
- `title`
- `summary`
- `detailedSummary`
- `category`
- `subcategory`
- `distractions`: optional list of backed-up distraction text summaries.
- `appSites`: optional text metadata for apps/sites when present.
- `isBackupGenerated`: optional source flag for generated fallback cards.

**Excluded Fields**

- `videoSummaryURL`
- `otherVideoSummaryURLs`
- screenshot paths
- recording chunk paths
- thumbnail or timelapse paths

**Validation Rules**

- `day` and `title` are required.
- Either both `startTs` and `endTs` are present, or both display time strings are present.
- If timestamps are present, `endTs` must be greater than or equal to `startTs`.
- Text fields may be empty only when the source record was empty; empty records do not count as meaningful restored text.

## BackedUpDistraction

Represents distraction text nested under a timeline card.

**Fields**

- `startTime`
- `endTime`
- `title`
- `summary`

**Excluded Fields**

- `videoSummaryURL`

**Validation Rules**

- `title` or `summary` must contain text if the distraction is included.

## BackedUpJournalEntry

Represents a daily journal text record.

**Fields**

- `day`
- `intentions`
- `notes`
- `goals`
- `reflections`
- `summary`
- `status`
- `createdAt`
- `updatedAt`

**Validation Rules**

- `day` must be a valid Dayflow date string.
- At least one journal text field must be non-empty for the record to count as meaningful text.
- `status` must map to an existing journal state or be treated as `draft` during import.

## BackedUpDailyStandup

Represents a daily standup text payload.

**Fields**

- `standupDay`
- `payloadJSON`
- `createdAt`
- `updatedAt`

**Validation Rules**

- `standupDay` must be a valid Gregorian date string.
- `payloadJSON` must be non-empty.
- Invalid `payloadJSON` rejects the standup record before import.

## ImportPreview

Represents the user-visible summary shown before import writes anything.

**Fields**

- `packageSummary`: date range, counts, creation metadata, text-only status.
- `recordsToAdd`
- `exactDuplicatesToSkip`
- `conflictsToSkip`
- `unsupportedItems`
- `warnings`

**Validation Rules**

- A preview can be shown only after package-level validation succeeds.
- Canceling from preview must produce no storage changes.

## ImportResult

Represents the user-visible outcome after a confirmed import.

**Fields**

- `addedTimelineCards`
- `addedJournalEntries`
- `addedDailyStandups`
- `skippedDuplicates`
- `skippedConflicts`
- `rejectedItems`
- `importedDateRange`
- `completedAt`

**Validation Rules**

- Added and skipped counts must sum to the validated package records.
- Failed imports must report zero added records and leave local storage unchanged.

## ImportConflict

Represents a local record collision found during preview or import.

**Fields**

- `recordType`
- `day`
- `sourceIdentity`
- `localIdentity`
- `reason`: `exact-duplicate`, `overlap-different-content`, or `unsupported-version`.
- `resolution`: v1 default is `skip-imported-record`.

**Validation Rules**

- Conflicts must be reported in preview and result summaries.
- No conflict may silently overwrite a local record.

## State Transitions

**Export**

1. Idle
2. Collecting records
3. Presenting save destination
4. Writing backup
5. Exported or failed/canceled

**Import**

1. Idle
2. Selecting backup file
3. Validating package
4. Showing preview
5. Applying confirmed import
6. Imported or failed/canceled

Canceled and failed states must not mutate local Dayflow text records.
