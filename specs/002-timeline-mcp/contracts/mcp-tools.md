# Contract: Dayflow Timeline MCP Tools

## Server Identity

- Name: `dayflow-timeline`
- Transport: stdio
- Runtime scope: local, read-only

## Tool: `get_timeline`

Fetch Dayflow timeline cards for a single Dayflow day or inclusive date range.

### Input Schema

```json
{
  "type": "object",
  "properties": {
    "date": {
      "type": "string",
      "description": "Single Dayflow day in YYYY-MM-DD format. Mutually exclusive with startDate/endDate."
    },
    "startDate": {
      "type": "string",
      "description": "Inclusive range start Dayflow day in YYYY-MM-DD format."
    },
    "endDate": {
      "type": "string",
      "description": "Inclusive range end Dayflow day in YYYY-MM-DD format."
    },
    "includeDetailedSummary": {
      "type": "boolean",
      "description": "Include detailedSummary when available. Defaults to true."
    },
    "format": {
      "type": "string",
      "enum": ["json", "markdown"],
      "description": "Return structured JSON only or include a readable markdown timeline. Defaults to json."
    },
    "limit": {
      "type": "number",
      "minimum": 1,
      "description": "Optional positive maximum number of cards to return."
    }
  },
  "additionalProperties": false
}
```

### Success Output

The tool returns MCP text content containing pretty-printed JSON. The same object should also be provided as structured content when supported by the SDK.

```json
{
  "request": {
    "mode": "date",
    "date": "2026-07-09",
    "startDate": null,
    "endDate": null,
    "includeDetailedSummary": true,
    "format": "json",
    "limit": null
  },
  "summary": "Fetched 2 timeline cards for 2026-07-09.",
  "itemCount": 2,
  "dayCount": 1,
  "truncated": false,
  "items": [
    {
      "day": "2026-07-09",
      "startTime": "9:00 AM",
      "endTime": "9:30 AM",
      "startTs": 1783558800,
      "endTs": 1783560600,
      "title": "Reviewed timeline MCP design",
      "summary": "Reviewed the connector design and validation plan.",
      "detailedSummary": "Optional detailed summary when requested.",
      "category": "Work",
      "subcategory": "Planning",
      "distractionsCount": 0,
      "appSites": {
        "primary": "codex",
        "secondary": null
      }
    }
  ]
}
```

When `format` is `markdown`, the top-level object includes a `markdown` string. `items` still remains present.

## Tool: `get_observations`

Fetch raw Dayflow observations for a single Dayflow day or inclusive date range.

### Input Schema

```json
{
  "type": "object",
  "properties": {
    "date": {
      "type": "string",
      "description": "Single Dayflow day in YYYY-MM-DD format. Mutually exclusive with startDate/endDate."
    },
    "startDate": {
      "type": "string",
      "description": "Inclusive range start Dayflow day in YYYY-MM-DD format."
    },
    "endDate": {
      "type": "string",
      "description": "Inclusive range end Dayflow day in YYYY-MM-DD format."
    },
    "limit": {
      "type": "number",
      "minimum": 1,
      "description": "Optional positive maximum number of observations to return."
    }
  },
  "additionalProperties": false
}
```

### Success Output

```json
{
  "request": {
    "mode": "range",
    "date": null,
    "startDate": "2026-07-08",
    "endDate": "2026-07-09",
    "limit": 50
  },
  "summary": "Fetched 3 observations for 2026-07-08 to 2026-07-09 across 2 days.",
  "itemCount": 3,
  "dayCount": 2,
  "truncated": false,
  "items": [
    {
      "day": "2026-07-08",
      "startTime": "11:10 PM",
      "endTime": "11:15 PM",
      "startTs": 1783516200,
      "endTs": 1783516500,
      "observation": "User reviewed Dayflow settings."
    }
  ]
}
```

## Error Contract

Errors must return MCP tool errors with `isError: true` and a clear message. Error messages must avoid stack traces and should explain how to correct the request.

Expected error cases:

- `invalid_date`: date string is not `YYYY-MM-DD` or is not a real date.
- `invalid_range`: range end is before range start.
- `invalid_combination`: caller mixed `date` with range fields or provided an incomplete range.
- `database_unavailable`: Dayflow database does not exist or cannot be opened read-only.
- `query_failed`: SQLite read failed unexpectedly.

## Privacy Contract

- The tools return text and metadata only.
- The tools must not read, encode, copy, or return video, screenshot, recording, thumbnail, or media file bytes.
- The tools must not write to Dayflow data or mutate local records.
- Logs must go to stderr or MCP logging, never stdout, so stdout remains reserved for MCP protocol traffic.
