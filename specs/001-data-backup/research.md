# Research: Data Backup

## Decision: Use a single versioned JSON backup package with a Dayflow-specific file extension

**Rationale**: The feature needs a portable, text-only artifact that can be exported on one Mac and imported on another. A single UTF-8 JSON document with a Dayflow-specific extension is inspectable, easy to validate before import, and avoids accidentally carrying media file bytes. The package will include `schemaVersion`, product metadata, date range, counts, `mediaIncluded: false`, and typed text record arrays.

**Alternatives considered**:

- Markdown export: already exists for timeline sharing, but it loses structure and cannot safely round-trip records.
- SQLite backup: existing internal maintenance backups use SQLite and GRDB, but they are database recovery artifacts and can include internal rows/media paths that do not match the user-facing text-only migration need.
- ZIP package: useful if media or multiple payload files are needed, but v1 explicitly excludes media, so a container adds complexity without value.

## Decision: Back up user-visible dated text records only in v1

**Rationale**: The specification asks for date and text content, excluding video backup. The v1 backup scope should include the user-visible dated text surfaces that support browsing and review: timeline card text, journal entries, and daily standup entries. Timeline card media references must be omitted or nulled. Raw screenshots, recordings, timelapse videos, thumbnail caches, LLM call logs, raw observations, chat history, and provider/account settings stay out of scope.

**Alternatives considered**:

- Include every text table: would pull in debug/LLM logs or raw observations that are not clearly user-facing and may expose more sensitive source material than expected.
- Only timeline cards: simpler, but would miss journal and standup text that users naturally treat as Dayflow data.
- Include app settings and provider credentials: not requested and conflicts with safe cross-machine backup expectations.

## Decision: Preserve Dayflow date strings and timestamps from the source backup

**Rationale**: Dayflow uses a 4 AM boundary for timeline days and stores both day strings and timestamps. Importing on another machine must not reassign records to neighboring dates because of locale, timezone, or calendar differences. The package therefore stores the Dayflow day string and, where available, start/end Unix timestamps and display clock strings. Import validation checks that timeline records have enough date/time information to preserve their original meaning.

**Alternatives considered**:

- Recompute Dayflow day on import from timestamps: can drift when importing on a machine in a different timezone.
- Store only display date/time strings: easier to read, but weaker for duplicate detection and time-range conflict checks.

## Decision: Use preserve-local conflict handling by default

**Rationale**: The safest import behavior is to never silently overwrite local Dayflow records. The importer identifies exact duplicates and overlapping records by record type plus Dayflow date and time identity. Exact duplicates are skipped. Conflicting records with different text are skipped and reported unless a later implementation phase explicitly adds a user-selected merge/replace option.

**Alternatives considered**:

- Always append: avoids data loss but creates duplicate timeline cards and duplicate daily records.
- Always overwrite: simple, but violates the requirement to avoid silent overwrite and risks losing local records.
- Interactive per-record merge: useful later, but too large for the first version and not required by the specification.

## Decision: Validate fully before writing and apply imports transactionally

**Rationale**: Invalid or corrupted backups must not change existing data. The importer decodes and validates the complete backup, builds an import preview, and only writes after user confirmation. Database writes for a confirmed import should run in one transaction where practical, with a result summary that reports added, skipped, preserved, and rejected records.

**Alternatives considered**:

- Stream records directly into storage while decoding: lower memory usage, but harder to provide preview and rollback guarantees.
- Best-effort partial import: can recover some data from damaged files, but it conflicts with the explicit requirement that invalid/incomplete backups leave existing data unchanged.

## Decision: Add backup controls to the existing Settings > Export surface

**Rationale**: Dayflow already has a Settings tab labeled Export and a date-range Markdown export. Users looking for migration data controls will naturally start there. The UI should keep Markdown export for sharing and add explicit "Export text backup" and "Import backup" actions with preview and completion summaries.

**Alternatives considered**:

- New Settings tab: adds navigation weight for a narrow feature.
- Storage tab: storage controls currently manage media disk usage and retention, while this feature is user data portability.
- Timeline toolbar: useful for copying current timeline text, but cross-machine backup is an app-level data operation.

## Decision: Keep backup service independent from internal database recovery backups

**Rationale**: `StorageManager+Maintenance` already creates SQLite recovery backups in Application Support. Those backups are for corruption recovery and are pruned automatically. User-facing text backups have different scope, retention, naming, validation, and import semantics, so the feature should not reuse the internal backup artifact.

**Alternatives considered**:

- Expose the internal SQLite backup folder: unsafe because it leaks implementation details and can include rows/paths outside the requested text scope.
- Add user import for internal SQLite backups: high risk, harder to merge safely, and not aligned with text-only portability.
