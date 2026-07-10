# Tasks: Dayflow Timeline MCP

**Input**: Design documents from `/specs/002-timeline-mcp/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

**Tests**: Tests are required for this feature. Follow TDD: write tests first, verify they fail, then implement.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the standalone MCP package and shared build/test configuration.

- [X] T001 Create MCP package directory structure in `mcp/dayflow-timeline-server/src/` and `mcp/dayflow-timeline-server/tests/`
- [X] T002 Create package manifest and scripts in `mcp/dayflow-timeline-server/package.json`
- [X] T003 Create TypeScript configuration in `mcp/dayflow-timeline-server/tsconfig.json`
- [X] T004 Add Node/TypeScript ignore patterns to `.gitignore`
- [X] T005 Install Node dependencies for `mcp/dayflow-timeline-server/package.json`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Shared types, date parsing, SQLite fixture support, and tool contracts needed by all stories.

**CRITICAL**: No user story work can begin until this phase is complete.

- [X] T006 [P] Create shared MCP/domain type declarations in `mcp/dayflow-timeline-server/src/types.ts`
- [X] T007 [P] Create failing Dayflow date-boundary tests in `mcp/dayflow-timeline-server/tests/dayflowDates.test.ts`
- [X] T008 Implement Dayflow date parsing and 04:00 boundary helpers in `mcp/dayflow-timeline-server/src/dayflowDates.ts`
- [X] T009 [P] Create failing SQLite fixture/repository tests in `mcp/dayflow-timeline-server/tests/timelineRepository.test.ts`
- [X] T010 Create SQLite command wrapper in `mcp/dayflow-timeline-server/src/sqlite.ts`
- [X] T011 Create repository skeleton and fixture query support in `mcp/dayflow-timeline-server/src/timelineRepository.ts`
- [X] T012 Create runtime config resolver in `mcp/dayflow-timeline-server/src/config.ts`

**Checkpoint**: Foundation can parse Dayflow date windows and read fixture SQLite databases in tests.

---

## Phase 3: User Story 1 - Retrieve Timeline Cards (Priority: P1) MVP

**Goal**: AI clients can retrieve structured and readable Dayflow timeline cards for one day or an inclusive date range.

**Independent Test**: Call the timeline tool handler against a fixture database and verify one-day and range results are sorted, text-only, and respect optional detail/format/limit settings.

### Tests for User Story 1

- [X] T013 [P] [US1] Create failing timeline formatter tests in `mcp/dayflow-timeline-server/tests/formatter.test.ts`
- [X] T014 [P] [US1] Create failing `get_timeline` tool tests in `mcp/dayflow-timeline-server/tests/tools.test.ts`

### Implementation for User Story 1

- [X] T015 [US1] Implement timeline card SQL mapping in `mcp/dayflow-timeline-server/src/timelineRepository.ts`
- [X] T016 [US1] Implement markdown and JSON-safe timeline formatting in `mcp/dayflow-timeline-server/src/formatter.ts`
- [X] T017 [US1] Implement `get_timeline` validation and handler in `mcp/dayflow-timeline-server/src/tools.ts`
- [X] T018 [US1] Register MCP server and `get_timeline` tool in `mcp/dayflow-timeline-server/src/index.ts`

**Checkpoint**: User Story 1 is fully functional and testable independently through the tool handler.

---

## Phase 4: User Story 2 - Retrieve Raw Observations (Priority: P2)

**Goal**: AI clients can retrieve raw observations for one Dayflow day or an inclusive date range.

**Independent Test**: Call the observations tool handler against a fixture database and verify chronological observation text plus empty-result behavior.

### Tests for User Story 2

- [X] T019 [P] [US2] Add failing observation repository tests in `mcp/dayflow-timeline-server/tests/timelineRepository.test.ts`
- [X] T020 [P] [US2] Add failing `get_observations` tool tests in `mcp/dayflow-timeline-server/tests/tools.test.ts`

### Implementation for User Story 2

- [X] T021 [US2] Implement observation SQL mapping in `mcp/dayflow-timeline-server/src/timelineRepository.ts`
- [X] T022 [US2] Implement `get_observations` validation and handler in `mcp/dayflow-timeline-server/src/tools.ts`
- [X] T023 [US2] Register `get_observations` tool in `mcp/dayflow-timeline-server/src/index.ts`

**Checkpoint**: User Stories 1 and 2 both work independently through local tool handlers.

---

## Phase 5: User Story 3 - Use the Connector from Codex (Priority: P3)

**Goal**: Codex can discover and call the Dayflow Timeline MCP server locally.

**Independent Test**: Build the server, add the Codex MCP configuration, and verify a real MCP client can call `get_timeline`.

### Tests for User Story 3

- [X] T024 [US3] Create MCP protocol smoke test in `mcp/dayflow-timeline-server/tests/mcpServer.test.ts`

### Implementation for User Story 3

- [X] T025 [US3] Add local setup and Codex configuration documentation in `mcp/dayflow-timeline-server/README.md`
- [X] T026 [US3] Build the MCP server in `mcp/dayflow-timeline-server/dist/`
- [X] T027 [US3] Add the `dayflow-timeline` MCP server entry to the local Codex configuration
- [X] T028 [US3] Verify MCP tool discovery and `get_timeline` call against a fixture or local Dayflow database

**Checkpoint**: Codex is configured with the connector and a timeline call has been verified.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Final validation, documentation consistency, and task completion.

- [X] T029 [P] Update `specs/002-timeline-mcp/quickstart.md` with any final command/config adjustments
- [X] T030 Run full MCP package validation with `npm test` and `npm run build` from `mcp/dayflow-timeline-server/`
- [X] T031 Verify all tasks in `specs/002-timeline-mcp/tasks.md` are marked complete

---

## Dependencies & Execution Order

### Phase Dependencies

- Setup (Phase 1): No dependencies.
- Foundational (Phase 2): Depends on setup and blocks all user stories.
- User Story 1 (Phase 3): Depends on foundational phase and is the MVP.
- User Story 2 (Phase 4): Depends on foundational phase; may reuse repository/tool utilities from User Story 1.
- User Story 3 (Phase 5): Depends on User Stories 1 and 2 because Codex validation needs registered tools.
- Polish (Phase 6): Depends on selected user stories being complete.

### User Story Dependencies

- User Story 1 (P1): Can start after foundational phase.
- User Story 2 (P2): Can start after foundational phase, but implementation should reuse the same query and tool handler patterns.
- User Story 3 (P3): Requires a built server and working tools before Codex configuration can be validated.

### Parallel Opportunities

- T006 and T007 can run in parallel after dependency installation.
- T013 and T014 can run in parallel once foundational tasks are done.
- T019 and T020 can run in parallel once User Story 1 tool patterns exist.
- T029 can run in parallel with final validation if command behavior is already known.

## Implementation Strategy

### MVP First

1. Complete setup and foundational tasks.
2. Complete User Story 1 and validate `get_timeline` independently.
3. Add User Story 2 for raw observations.
4. Configure Codex and run end-to-end MCP validation.

### Validation Gates

- Tests must be observed failing before corresponding implementation tasks.
- `npm test` must pass before Codex configuration is considered valid.
- `npm run build` must pass before configuring Codex to point at `dist/index.js`.
- Final completion requires a successful MCP call, not only successful unit tests.
