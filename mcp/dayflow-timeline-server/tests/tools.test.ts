import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { getObservationsTool, getTimelineTool } from "../src/tools.js";
import type { ObservationResult, TimelineCardResult, ToolResult } from "../src/types.js";

test("getTimelineTool returns structured timeline data and markdown when requested", async () => {
  const fixture = createFixtureDatabase();
  try {
    const response = await getTimelineTool(
      { date: "2026-07-09", format: "markdown", limit: 1 },
      { dbPath: fixture.dbPath }
    );

    assert.equal(response.isError, undefined);
    const result = response.structuredContent as unknown as ToolResult<TimelineCardResult>;
    assert.equal(result.itemCount, 1);
    assert.equal(result.dayCount, 1);
    assert.equal(result.truncated, true);
    assert.equal(result.items[0]?.title, "Morning planning");
    assert.match(result.markdown ?? "", /Morning planning/);
    assert.match(response.content[0]?.text ?? "", /"itemCount": 1/);
  } finally {
    fixture.cleanup();
  }
});

test("getTimelineTool returns MCP tool errors for invalid dates", async () => {
  const response = await getTimelineTool(
    { date: "2026-99-99" },
    { dbPath: "/tmp/does-not-matter.sqlite" }
  );

  assert.equal(response.isError, true);
  assert.match(response.content[0]?.text ?? "", /Invalid date/);
});

test("getObservationsTool returns chronological observations", async () => {
  const fixture = createFixtureDatabase();
  try {
    const response = await getObservationsTool(
      { date: "2026-07-09", limit: 1 },
      { dbPath: fixture.dbPath }
    );

    assert.equal(response.isError, undefined);
    const result = response.structuredContent as unknown as ToolResult<ObservationResult>;
    assert.equal(result.itemCount, 1);
    assert.equal(result.dayCount, 1);
    assert.equal(result.items[0]?.observation, "Planned the MCP implementation.");
    assert.match(response.content[0]?.text ?? "", /"observation": "Planned the MCP implementation\."/);
  } finally {
    fixture.cleanup();
  }
});

test("getObservationsTool returns empty successful results", async () => {
  const fixture = createFixtureDatabase();
  try {
    const response = await getObservationsTool({ date: "2026-07-10" }, { dbPath: fixture.dbPath });

    assert.equal(response.isError, undefined);
    const result = response.structuredContent as unknown as ToolResult<ObservationResult>;
    assert.equal(result.itemCount, 0);
    assert.match(result.summary, /Fetched 0 observations/);
  } finally {
    fixture.cleanup();
  }
});

function createFixtureDatabase(): { dbPath: string; cleanup: () => void } {
  const dir = mkdtempSync(join(tmpdir(), "dayflow-mcp-tool-"));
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
      ),
      (
        '10:00 AM', '11:00 AM', ${ts(2026, 7, 9, 10, 0)}, ${ts(2026, 7, 9, 11, 0)},
        '2026-07-09', 'MCP implementation', 'Implemented the connector.', 'Work', 'Coding',
        'Built and tested the connector.', NULL, '/tmp/implementation.mov', 0
      );
      INSERT INTO observations (
        batch_id, start_ts, end_ts, observation, metadata, llm_model
      ) VALUES
      (
        1, ${ts(2026, 7, 9, 9, 0)}, ${ts(2026, 7, 9, 9, 5)},
        'Planned the MCP implementation.', NULL, 'fixture'
      ),
      (
        1, ${ts(2026, 7, 9, 10, 0)}, ${ts(2026, 7, 9, 10, 5)},
        'Implemented the connector.', NULL, 'fixture'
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
