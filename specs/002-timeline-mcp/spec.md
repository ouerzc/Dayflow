# Feature Specification: Dayflow Timeline MCP

**Feature Branch**: `002-timeline-mcp`

**Created**: 2026-07-09

**Status**: Draft

**Input**: User description: "Build a local read-only MCP connector so AI clients can retrieve Dayflow timeline cards and raw observations for a single Dayflow day or a given date range, then configure Codex to use it and verify calls work."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Retrieve Timeline Cards (Priority: P1)

As a Dayflow user working in an AI assistant, I want to ask for timeline cards for a single Dayflow day or a date range so the assistant can reason over my recorded activity without manual copy/paste.

**Why this priority**: Timeline cards are the primary user-facing timeline summary. This is the MVP because it directly answers the requested "daily or time-period timeline information" need.

**Independent Test**: Configure the connector against a Dayflow data store with known timeline cards, request one day and one multi-day range, and verify the assistant receives the expected cards in chronological order.

**Acceptance Scenarios**:

1. **Given** Dayflow has timeline cards for a requested Dayflow day, **When** the user asks the assistant for that day, **Then** the assistant receives the matching cards with day, time range, title, summary, category, and optional details.
2. **Given** Dayflow has timeline cards across several requested days, **When** the user asks the assistant for a start day and end day, **Then** the assistant receives all matching cards in chronological order and grouped or labeled by Dayflow day.
3. **Given** the user requests a human-readable result, **When** the connector is called with a readable output preference, **Then** it returns a formatted timeline summary suitable for direct assistant response.

---

### User Story 2 - Retrieve Raw Observations (Priority: P2)

As a Dayflow user debugging or auditing the timeline, I want the assistant to retrieve lower-level observations for a day or date range so it can inspect source text behind generated timeline summaries.

**Why this priority**: Raw observations are useful for deeper analysis, but timeline cards remain the main user workflow.

**Independent Test**: Configure the connector against a Dayflow data store with known observations, request one day and one range, and verify the assistant receives the expected observation text in chronological order.

**Acceptance Scenarios**:

1. **Given** Dayflow has observations for a requested day, **When** the user asks the assistant for raw observations, **Then** the assistant receives observation text with day and time range context.
2. **Given** a range contains no observations, **When** the assistant requests observations for that range, **Then** the connector returns an empty result with a clear summary instead of failing.

---

### User Story 3 - Use the Connector from Codex (Priority: P3)

As a Dayflow developer-user, I want Codex configured with the Dayflow connector so I can call it from Codex and verify the integration works end to end.

**Why this priority**: The connector is only useful for the requested workflow when a real MCP-capable client can discover and call it.

**Independent Test**: Add the connector to Codex configuration, restart or reload the relevant client context if required, list the available Dayflow tools, and call at least one timeline query successfully.

**Acceptance Scenarios**:

1. **Given** the connector is installed locally, **When** Codex loads its configured connectors, **Then** Dayflow timeline tools are discoverable.
2. **Given** Codex can discover the tools, **When** a timeline query is called for a valid day or date range, **Then** Codex receives a successful result from local Dayflow data.

---

### Edge Cases

- The caller provides both a single day and a date range.
- The caller provides only one side of a date range.
- The caller provides invalid date strings or a range where the end day is before the start day.
- The requested day or range has no timeline cards or observations.
- The Dayflow data store cannot be found or opened.
- The query result is large enough that detailed text could overwhelm the assistant context.
- Timeline records reference media paths or media-derived fields that should not be exposed as copied media content.
- Dayflow's day boundary is 04:00 local time rather than midnight.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The connector MUST expose a read-only capability for retrieving timeline cards by either a single Dayflow day or an inclusive Dayflow date range.
- **FR-002**: The connector MUST expose a read-only capability for retrieving raw observations by either a single Dayflow day or an inclusive Dayflow date range.
- **FR-003**: The connector MUST reject requests that mix a single day with a date range, omit required range boundaries, include invalid date strings, or specify an end day before the start day.
- **FR-004**: The connector MUST interpret Dayflow days using the existing Dayflow 04:00 local-time boundary.
- **FR-005**: Timeline card results MUST include enough text context for assistant reasoning: Dayflow day, start and end time, title, summary, category, subcategory when present, app/site metadata when present, and optional detailed summary.
- **FR-006**: Observation results MUST include Dayflow day, start and end time, and observation text in chronological order.
- **FR-007**: The connector MUST support a structured result format for programmatic assistant use.
- **FR-008**: The connector MUST support a human-readable timeline output for direct assistant response when requested.
- **FR-009**: The connector MUST avoid exposing video, screenshot, thumbnail, recording, or media file contents.
- **FR-010**: The connector MUST provide clear, non-crashing error responses when local Dayflow data is unavailable or a query cannot be served.
- **FR-011**: The connector MUST support an optional result limit to keep large responses manageable.
- **FR-012**: The delivered setup MUST include instructions or configuration that allows Codex to discover and call the connector locally.

### Key Entities *(include if feature involves data)*

- **Timeline Query**: A user or assistant request for either one Dayflow day or an inclusive date range, plus optional detail and size preferences.
- **Timeline Card Result**: A text-only representation of a Dayflow timeline card, including Dayflow day, time range, title, summary, category, and optional supporting metadata.
- **Observation Result**: A text-only representation of raw observation data with Dayflow day and time range context.
- **Connector Configuration**: The local client configuration needed for Codex to discover and invoke the Dayflow connector.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user can retrieve timeline cards for a known Dayflow day through the assistant in under 10 seconds on a typical local data set.
- **SC-002**: A user can retrieve timeline cards across a 7-day range through the assistant with records returned in chronological order and without manual copy/paste.
- **SC-003**: Invalid date input produces a clear error response 100% of the time in validation scenarios.
- **SC-004**: Empty day and empty range queries return successful empty results with a clear summary 100% of the time in validation scenarios.
- **SC-005**: Codex can discover the Dayflow connector tools and successfully call at least one timeline query in an end-to-end validation.

## Assumptions

- The connector is local-first and reads data already stored by Dayflow on the same Mac.
- The first version is read-only and does not create, update, delete, classify, or reprocess Dayflow records.
- Timeline cards and raw observations are the first supported data surfaces; journal, daily standup, settings, accounts, and media assets are out of scope for this feature.
- The user controls local connector installation and grants any filesystem access required by the MCP client environment.
- A result limit is acceptable for context management as long as the response states when it was applied.
