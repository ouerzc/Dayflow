# Quickstart: Dayflow Timeline MCP

## Prerequisites

- macOS with Node.js 22+.
- `sqlite3` available on PATH.
- A Dayflow database at `~/Library/Application Support/Dayflow/chunks.sqlite`, or a test database path to provide via `DAYFLOW_DB_PATH`.

## Build and Test

```bash
cd mcp/dayflow-timeline-server
npm install
npm test
npm run build
```

Expected result:

- TypeScript compiles.
- Unit tests pass for date parsing, query validation, SQLite fixture reads, formatters, and tool handlers.

## Run the MCP Server Manually

```bash
cd mcp/dayflow-timeline-server
DAYFLOW_DB_PATH="$HOME/Library/Application Support/Dayflow/chunks.sqlite" npm start
```

Expected result:

- The process starts and waits for MCP stdio messages.
- Diagnostic logs, if any, go to stderr only.

## Codex Configuration

Add a local MCP server entry to the Codex MCP configuration using the built server:

```toml
[mcp_servers.dayflow-timeline]
type = "stdio"
command = "node"
args = ["/Users/zhizix/code/Dayflow/mcp/dayflow-timeline-server/dist/src/index.js"]

[mcp_servers.dayflow-timeline.env]
DAYFLOW_DB_PATH = "/Users/zhizix/Library/Application Support/Dayflow/chunks.sqlite"
```

If Codex uses a different local config syntax, use the equivalent command, args, and environment values.

## End-to-End Validation

1. Build the server.
2. Configure Codex with the `dayflow-timeline` MCP server entry.
3. Reload or restart the Codex session if required for MCP discovery.
4. Verify tools are discoverable:
   - `get_timeline`
   - `get_observations`
5. Call:

```json
{
  "date": "2026-07-09",
  "format": "json",
  "limit": 5
}
```

Expected result:

- Codex receives a successful `get_timeline` response.
- Empty local data returns a successful response with `itemCount: 0`.
- Invalid input such as `{ "date": "2026-99-99" }` returns a clear tool error.

## Validation Notes

- Dayflow days use a 04:00 local-time boundary.
- The connector is read-only; it must not create, update, or delete Dayflow records.
- The connector must not return video, screenshot, recording, thumbnail, or media file bytes.
