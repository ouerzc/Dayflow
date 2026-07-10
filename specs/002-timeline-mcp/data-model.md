# Data Model: Dayflow Timeline MCP

## TimelineQuery

Represents the caller's requested Dayflow time window.

Fields:

- `date`: Optional single Dayflow day in `YYYY-MM-DD`.
- `startDate`: Optional inclusive range start Dayflow day in `YYYY-MM-DD`.
- `endDate`: Optional inclusive range end Dayflow day in `YYYY-MM-DD`.
- `includeDetailedSummary`: Optional boolean for timeline cards; defaults to true.
- `format`: Optional timeline output mode; `json` by default, `markdown` when the caller wants readable text.
- `limit`: Optional positive integer maximum number of returned records.

Validation:

- A query must provide either `date` or both `startDate` and `endDate`.
- A query must not provide `date` together with range fields.
- `startDate` must be less than or equal to `endDate`.
- All date strings must be valid Gregorian dates in `YYYY-MM-DD`.
- Dayflow day bounds are local 04:00 at the start date to local 04:00 after the end date.

## TimelineCardResult

Text-only timeline card returned by `get_timeline`.

Fields:

- `day`: Dayflow day string.
- `startTime`: Display start time.
- `endTime`: Display end time.
- `startTs`: Unix start timestamp when present in storage.
- `endTs`: Unix end timestamp when present in storage.
- `title`: Timeline card title.
- `summary`: Timeline card summary.
- `detailedSummary`: Optional detailed summary when requested and available.
- `category`: Timeline category.
- `subcategory`: Optional subcategory.
- `distractionsCount`: Count of nested distractions if present.
- `appSites`: Optional primary/secondary app or site metadata.

Rules:

- Results are sorted chronologically.
- Soft-deleted records are excluded.
- Media paths and media file bytes are not returned.
- Detailed summaries can be omitted by caller preference or response-size policy.

## ObservationResult

Raw observation returned by `get_observations`.

Fields:

- `day`: Dayflow day derived from the observation start timestamp using the 04:00 boundary.
- `startTime`: Local display start time.
- `endTime`: Local display end time.
- `startTs`: Unix start timestamp.
- `endTs`: Unix end timestamp.
- `observation`: Observation text.

Rules:

- Results are sorted chronologically.
- Optional metadata and model information are not returned in v1 unless later required.

## ToolResult

Top-level response shared by MCP tools.

Fields:

- `request`: Normalized request metadata, including mode, dates, detail preferences, and limit.
- `summary`: Human-readable summary of what was returned.
- `itemCount`: Number of returned cards or observations after limit application.
- `dayCount`: Number of Dayflow days represented when applicable.
- `truncated`: Whether optional detail was omitted or a limit was applied.
- `items`: Structured records.
- `markdown`: Optional readable timeline text for `get_timeline` when requested.

Validation:

- Errors must be returned as MCP tool errors with actionable messages.
- Empty results are successful responses with `itemCount: 0`.

## ConnectorConfiguration

Local configuration needed for Codex or another MCP client.

Fields:

- `command`: Node executable or package command that launches the server.
- `args`: Arguments needed to run the built server.
- `env.DAYFLOW_DB_PATH`: Optional override for Dayflow database location.

Rules:

- Configuration must run locally.
- Runtime must not require network access.
- The server process communicates over stdio and must not write debug logs to stdout.
