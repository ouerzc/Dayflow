# Implementation Plan: Dayflow Timeline MCP

**Branch**: `002-timeline-mcp` | **Date**: 2026-07-09 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/002-timeline-mcp/spec.md`

## Summary

Add a local, read-only MCP connector that lets Codex and other MCP-capable AI clients retrieve Dayflow timeline cards and raw observations for a single Dayflow day or an inclusive date range. The implementation will live outside the macOS app as a lightweight stdio MCP server, read the existing local Dayflow SQLite database in read-only mode, expose two tools (`get_timeline` and `get_observations`), and include Codex configuration plus end-to-end validation instructions.

## Technical Context

**Language/Version**: TypeScript targeting Node.js 22+

**Primary Dependencies**: `@modelcontextprotocol/sdk`, `zod`, TypeScript, Node.js standard library, system `sqlite3` CLI

**Storage**: Read-only access to the existing Dayflow SQLite database at `~/Library/Application Support/Dayflow/chunks.sqlite`, with `DAYFLOW_DB_PATH` override for tests and non-default installations

**Testing**: Node.js built-in test runner, TypeScript compilation, temporary SQLite fixture databases created with `sqlite3`

**Target Platform**: macOS local development and local MCP clients

**Project Type**: Local MCP server package inside the existing Dayflow repository

**Performance Goals**: Return a one-day timeline query in under 10 seconds on a typical local Dayflow data set; return a 7-day range without manual copy/paste; keep large outputs bounded by optional limits and detail controls

**Constraints**: Local-first, offline capable, read-only, no media file bytes, no writes to Dayflow data, compatible with stdio MCP clients, clear non-crashing errors, no native npm SQLite dependency for v1

**Scale/Scope**: Personal local Dayflow history; first version covers timeline cards and raw observations only, not journal, daily standup, settings, account, media, or reprocessing controls

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

Project constitution is still the generated placeholder and contains no enforceable project-specific principles. Gate status is PASS with these feature-level constraints carried forward from the specification:

- Local-first and offline: connector reads local Dayflow data and does not require network access at runtime.
- Read-only safety: connector must not mutate Dayflow database rows or media files.
- Privacy boundary: connector must return text timeline/observation data only and must not copy video, screenshot, recording, thumbnail, or media bytes.
- Testability: query behavior, validation errors, empty results, and MCP tool calls must be covered by focused automated tests plus an end-to-end Codex validation guide.

Post-design re-check: PASS. Phase 0 and Phase 1 artifacts keep the design local, read-only, text-only, and independently verifiable.

## Project Structure

### Documentation (this feature)

```text
specs/002-timeline-mcp/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── mcp-tools.md
└── tasks.md
```

### Source Code (repository root)

```text
mcp/dayflow-timeline-server/
├── package.json
├── tsconfig.json
├── README.md
├── src/
│   ├── index.ts
│   ├── config.ts
│   ├── dayflowDates.ts
│   ├── formatter.ts
│   ├── sqlite.ts
│   ├── timelineRepository.ts
│   ├── tools.ts
│   └── types.ts
└── tests/
    ├── dayflowDates.test.ts
    ├── formatter.test.ts
    ├── timelineRepository.test.ts
    └── tools.test.ts
```

**Structure Decision**: Keep the MCP server in `mcp/dayflow-timeline-server` as an independent Node package. This avoids coupling MCP stdio lifecycle to the SwiftUI app process, avoids adding an Xcode command-line target to an already dirty app project, and keeps local AI connector concerns separate from the macOS app source. The server reads the existing database through a narrow repository layer and exposes MCP tools through a separate registration layer so query logic can be tested without a live MCP client.

## Phase 0: Research

Research decisions are captured in [research.md](./research.md). All technical unknowns from the context are resolved:

- MCP runtime and SDK choice
- SQLite access strategy
- Dayflow date boundary handling
- Output formats and size controls
- Codex configuration and validation strategy
- Privacy and read-only constraints

## Phase 1: Design & Contracts

Design artifacts are complete:

- [data-model.md](./data-model.md)
- [contracts/mcp-tools.md](./contracts/mcp-tools.md)
- [quickstart.md](./quickstart.md)

Agent context update is handled by `.specify/extensions/agent-context/scripts/bash/update-agent-context.sh specs/002-timeline-mcp/plan.md`.

## Complexity Tracking

No constitution violations or complexity exceptions are required.
