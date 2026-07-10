# Research: Dayflow Timeline MCP

## Decision: Build an independent local stdio MCP server

**Rationale**: The requested client integration is MCP-oriented and local. A stdio MCP server matches how desktop AI clients launch local connectors, avoids opening a network port, and keeps the connector lifecycle under the MCP client instead of the macOS app. Keeping it independent from the SwiftUI app also avoids adding runtime transport concerns to the app process.

**Alternatives considered**:

- HTTP API in the app: useful for scripts, but it requires port management, local authentication, and a separate MCP wrapper for AI clients.
- Embedded MCP transport in the macOS app: tighter Swift reuse, but harder to launch from Codex and couples AI tool availability to app process state.
- One-off export command: simpler, but does not satisfy MCP tool discovery and direct assistant invocation.

## Decision: Use the official TypeScript MCP SDK with Node.js 22+

**Rationale**: The TypeScript SDK is mature for MCP server development and supports stdio tools with schema validation and structured output. Node.js 22 is available in the workspace, and the MCP server can be packaged independently from the Swift app.

**Alternatives considered**:

- Python MCP SDK: strong SQLite support through the standard library, but adds a Python packaging path to a repo that otherwise already has Node tooling available for local connectors.
- Swift MCP SDK: closer to app models, but the Swift SDK is less mature and would require more Xcode target/project changes.
- Hand-written JSON-RPC: avoids SDK dependency but increases protocol risk and maintenance burden.

## Decision: Query SQLite through the system `sqlite3` CLI in read-only mode

**Rationale**: Dayflow already stores timeline cards and observations in SQLite. Using the system `sqlite3` CLI keeps v1 free of native npm SQLite dependencies, avoids install-time compilation problems, and still allows safe read-only access through `execFile` with validated numeric query values.

**Alternatives considered**:

- Native npm SQLite package: convenient API but increases native build and distribution risk.
- Direct GRDB reuse: would require a Swift executable target and more project coupling.
- Copying the database before reads: safer under heavy writes but slower and unnecessary for read-only local queries with SQLite WAL support.

## Decision: Preserve Dayflow's 04:00 local-time day boundary

**Rationale**: Existing Dayflow timeline queries use a 04:00 local-time boundary. External assistant calls must match the in-app timeline, otherwise "today" and date ranges around midnight will return surprising records.

**Alternatives considered**:

- Calendar-midnight boundaries: familiar but inconsistent with Dayflow.
- UTC boundaries: deterministic but not user-facing for local daily activity.
- Reading only the stored `day` field: simple for timeline cards but not sufficient for raw observations, which need timestamp range filtering.

## Decision: Support structured JSON and human-readable timeline output

**Rationale**: Assistants need structured content for tool reasoning, while users often want a direct readable timeline summary. The connector should return structured data by default and optionally produce markdown for timeline cards.

**Alternatives considered**:

- JSON only: simpler, but pushes formatting work into every assistant prompt.
- Markdown only: readable, but loses structure and makes downstream reasoning brittle.
- Full backup package format: too broad for this connector and includes unrelated user data surfaces.

## Decision: Configure Codex with a local command and validate with a real tool call

**Rationale**: The final requested state is not only code in the repo; Codex must be configured and the connector must be callable. The quickstart and implementation tasks therefore include building the server, adding a Codex MCP configuration entry, and verifying tool discovery plus at least one timeline call.

**Alternatives considered**:

- Stop at unit tests: verifies logic but not the requested client integration.
- Document manual config only: insufficient because the user explicitly wants Codex configured.
- Use MCP Inspector only: useful diagnostic, but does not prove Codex configuration.
