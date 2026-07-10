import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { InMemoryTransport } from "@modelcontextprotocol/sdk/inMemory.js";
import { createDayflowTimelineServer } from "../src/index.js";

test("MCP server lists and calls Dayflow timeline tools", async () => {
  const fixture = createFixtureDatabase();
  const server = createDayflowTimelineServer({ dbPath: fixture.dbPath });
  const client = new Client({ name: "dayflow-test-client", version: "0.1.0" });
  const [clientTransport, serverTransport] = InMemoryTransport.createLinkedPair();

  try {
    await Promise.all([server.connect(serverTransport), client.connect(clientTransport)]);

    const tools = await client.listTools();
    assert.deepEqual(
      tools.tools.map((tool) => tool.name).sort(),
      ["get_observations", "get_timeline"]
    );

    const result = await client.callTool({
      name: "get_timeline",
      arguments: { date: "2026-07-09", limit: 1 },
    });
    assert.equal("isError" in result ? result.isError : undefined, undefined);
    const content =
      "content" in result && Array.isArray(result.content)
        ? (result.content as Array<{ type: string; text?: string }>)
        : [];
    const text = content[0]?.type === "text" ? content[0].text ?? "" : "";
    assert.match(text, /Morning planning/);
  } finally {
    await client.close();
    await server.close();
    fixture.cleanup();
  }
});

function createFixtureDatabase(): { dbPath: string; cleanup: () => void } {
  const dir = mkdtempSync(join(tmpdir(), "dayflow-mcp-protocol-"));
  const dbPath = join(dir, "chunks.sqlite");

  execFileSync("sqlite3", [
    dbPath,
    `
      CREATE TABLE timeline_cards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id INTEGER,
        start TEXT NOT NULL,
        end TEXT NOT NULL,
        start_ts INTEGER,
        end_ts INTEGER,
        day DATE NOT NULL,
        title TEXT NOT NULL,
        summary TEXT,
        category TEXT NOT NULL,
        subcategory TEXT,
        detailed_summary TEXT,
        metadata TEXT,
        video_summary_url TEXT,
        created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        is_deleted INTEGER NOT NULL DEFAULT 0
      );
      CREATE TABLE observations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id INTEGER NOT NULL,
        start_ts INTEGER NOT NULL,
        end_ts INTEGER NOT NULL,
        observation TEXT NOT NULL,
        metadata TEXT,
        llm_model TEXT,
        created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
      );
      INSERT INTO timeline_cards (
        start, end, start_ts, end_ts, day, title, summary, category, subcategory,
        detailed_summary, metadata, video_summary_url, is_deleted
      ) VALUES
      (
        '9:00 AM', '9:30 AM', ${ts(2026, 7, 9, 9, 0)}, ${ts(2026, 7, 9, 9, 30)},
        '2026-07-09', 'Morning planning', 'Planned the MCP implementation.', 'Work', 'Planning',
        'Reviewed scope and tasks.', NULL, '/tmp/morning.mov', 0
      );
    `,
  ]);

  return {
    dbPath,
    cleanup: () => rmSync(dir, { recursive: true, force: true }),
  };
}

function ts(year: number, month: number, day: number, hour: number, minute: number): number {
  return Math.floor(new Date(year, month - 1, day, hour, minute, 0).getTime() / 1000);
}
