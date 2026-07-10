# Dayflow Timeline MCP Server

Local read-only MCP server for querying Dayflow timeline cards and raw observations from AI clients.

## Tools

- `get_timeline`: fetch timeline cards for either `date` or `startDate`/`endDate`.
- `get_observations`: fetch raw observations for either `date` or `startDate`/`endDate`.

Dayflow days use the app's 04:00 local-time boundary. The server returns text and metadata only; it does not read or return video, screenshot, recording, thumbnail, or media file bytes.

## Setup

```bash
cd /Users/zhizix/code/Dayflow/mcp/dayflow-timeline-server
npm install
npm test
npm run build
```

## Run

```bash
DAYFLOW_DB_PATH="$HOME/Library/Application Support/Dayflow/chunks.sqlite" npm start
```

The process communicates over stdio. Do not pipe stdout for logs; diagnostics go to stderr.

## Codex Config

Add this to `/Users/zhizix/.codex/config.toml`:

```toml
[mcp_servers.dayflow-timeline]
type = "stdio"
command = "node"
args = ["/Users/zhizix/code/Dayflow/mcp/dayflow-timeline-server/dist/src/index.js"]

[mcp_servers.dayflow-timeline.env]
DAYFLOW_DB_PATH = "/Users/zhizix/Library/Application Support/Dayflow/chunks.sqlite"
```

Restart or reload Codex MCP servers after editing the config.

## Example Inputs

```json
{
  "date": "2026-07-09",
  "format": "markdown",
  "limit": 10
}
```

```json
{
  "startDate": "2026-07-01",
  "endDate": "2026-07-09",
  "includeDetailedSummary": false
}
```

## Validation

Use the built-in tests for logic and MCP protocol smoke coverage:

```bash
npm test
```

For a live client, list tools after Codex reloads MCP configuration. Expected tools:

- `get_timeline`
- `get_observations`
