# Contract: Dayflow Text Backup File Format

## Purpose

Define the portable text-only package exchanged by export and import. This is a user-facing data portability contract, not an internal database backup.

## File Expectations

- File extension: `.dayflowbackup`
- Encoding: UTF-8
- Top-level structure: one JSON object
- Media policy: no video, screenshot, recording, thumbnail, timelapse, or media file bytes
- Network policy: file can be created and imported offline

## Required Top-Level Fields

```json
{
  "format": "com.dayflow.text-backup",
  "schemaVersion": 1,
  "createdAt": "2026-07-08T09:00:00Z",
  "appVersion": "1.0",
  "backupScope": "text-only",
  "mediaIncluded": false,
  "dateRange": {
    "startDay": "2026-07-01",
    "endDay": "2026-07-08",
    "dayCount": 8
  },
  "counts": {
    "timelineCardCount": 0,
    "journalEntryCount": 0,
    "dailyStandupCount": 0,
    "totalTextRecordCount": 0
  },
  "timelineCards": [],
  "journalEntries": [],
  "dailyStandups": []
}
```

## Timeline Card Contract

Each `timelineCards` item represents a text-only timeline card:

- `day`: required Dayflow date, `yyyy-MM-dd`.
- `startTimestamp` and `endTimestamp`: required when timestamp fields are absent.
- `startTs` and `endTs`: optional source Unix timestamps; if present, both must be present.
- `title`: required.
- `summary`, `detailedSummary`, `category`, `subcategory`: text fields.
- `distractions`: optional text-only nested records.
- `appSites`: optional text metadata.

The following fields must not be present with usable media paths:

- `videoSummaryURL`
- `otherVideoSummaryURLs`
- screenshot path fields
- recording path fields
- thumbnail path fields

If a future package includes those keys, v1 import must ignore them or reject the record according to validation policy, and it must not load or copy the referenced media.

## Journal Entry Contract

Each `journalEntries` item represents one dated journal record:

- `day`: required Dayflow date, `yyyy-MM-dd`.
- `intentions`, `notes`, `goals`, `reflections`, `summary`: optional text fields.
- `status`: optional known journal status.
- `createdAt`, `updatedAt`: optional timestamps for display and traceability.

At least one journal text field must be non-empty for the record to count as meaningful text.

## Daily Standup Contract

Each `dailyStandups` item represents one standup day:

- `standupDay`: required Gregorian date, `yyyy-MM-dd`.
- `payloadJSON`: required non-empty standup payload string.
- `createdAt`, `updatedAt`: optional timestamps.

The payload must be valid JSON before import applies changes.

## Validation Contract

Import preview must reject the package before any write when:

- The file is not valid UTF-8 JSON.
- `format` is not `com.dayflow.text-backup`.
- `schemaVersion` is unsupported.
- `backupScope` is not `text-only`.
- `mediaIncluded` is not `false`.
- Counts do not match arrays.
- Required date fields are invalid.
- Required text identity fields are missing.

## Conflict Contract

Import identity is determined by record type plus date identity:

- Timeline cards: `day` plus `startTs/endTs` when available; otherwise `day` plus display start/end time.
- Journal entries: `day`.
- Daily standups: `standupDay`.

V1 resolution:

- Exact duplicate: skip imported record and report as skipped duplicate.
- Same identity with different content: preserve local record, skip imported record, report conflict.
- New identity: add imported record.

No import path may silently overwrite local records.
