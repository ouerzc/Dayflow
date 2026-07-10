import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { getDayflowWindow } from "../src/dayflowDates.js";
import { fetchObservations, fetchTimelineCards } from "../src/timelineRepository.js";

test("fetchTimelineCards returns text-only active cards in chronological order", async () => {
  const fixture = createFixtureDatabase();
  try {
    const window = getDayflowWindow({ date: "2026-07-09" });
    const cards = await fetchTimelineCards(fixture.dbPath, window, {
      includeDetailedSummary: true,
    });

    assert.equal(cards.length, 2);
    assert.deepEqual(
      cards.map((card) => card.title),
      ["Morning planning", "MCP implementation"]
    );
    assert.equal(cards[0].day, "2026-07-09");
    assert.equal(cards[0].startTime, "9:00 AM");
    assert.equal(cards[0].endTime, "9:30 AM");
    assert.equal(cards[0].category, "Work");
    assert.equal(cards[0].subcategory, "Planning");
    assert.equal(cards[0].detailedSummary, "Reviewed scope and tasks.");
    assert.equal(cards[0].distractionsCount, 1);
    assert.deepEqual(cards[0].appSites, { primary: "codex", secondary: null });
    assert.equal(Object.hasOwn(cards[0], "videoSummaryURL"), false);
  } finally {
    fixture.cleanup();
  }
});

test("fetchTimelineCards supports inclusive date ranges and limits", async () => {
  const fixture = createFixtureDatabase();
  try {
    const window = getDayflowWindow({ startDate: "2026-07-08", endDate: "2026-07-09" });
    const cards = await fetchTimelineCards(fixture.dbPath, window, {
      includeDetailedSummary: false,
      limit: 2,
    });

    assert.equal(cards.length, 2);
    assert.deepEqual(
      cards.map((card) => card.day),
      ["2026-07-08", "2026-07-09"]
    );
    assert.equal(Object.hasOwn(cards[0], "detailedSummary"), false);
  } finally {
    fixture.cleanup();
  }
});

test("fetchObservations returns chronological observations with Dayflow day labels", async () => {
  const fixture = createFixtureDatabase();
  try {
    const window = getDayflowWindow({ startDate: "2026-07-08", endDate: "2026-07-09" });
    const observations = await fetchObservations(fixture.dbPath, window, { limit: 2 });

    assert.equal(observations.length, 2);
    assert.deepEqual(
      observations.map((observation) => observation.day),
      ["2026-07-08", "2026-07-09"]
    );
    assert.deepEqual(
      observations.map((observation) => observation.observation),
      ["Wrapped prior day work.", "Planned the MCP implementation."]
    );
    assert.equal(observations[1]?.startTime, "9:00 AM");
  } finally {
    fixture.cleanup();
  }
});

function createFixtureDatabase(): { dbPath: string; cleanup: () => void } {
  const dir = mkdtempSync(join(tmpdir(), "dayflow-mcp-"));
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
        '11:30 PM', '11:45 PM', ${ts(2026, 7, 8, 23, 30)}, ${ts(2026, 7, 8, 23, 45)},
        '2026-07-08', 'Previous day wrap', 'Closed out prior work.', 'Work', 'Review',
        'Detailed previous day note.', NULL, '/tmp/previous.mov', 0
      ),
      (
        '9:00 AM', '9:30 AM', ${ts(2026, 7, 9, 9, 0)}, ${ts(2026, 7, 9, 9, 30)},
        '2026-07-09', 'Morning planning', 'Planned the MCP implementation.', 'Work', 'Planning',
        'Reviewed scope and tasks.',
        '{"distractions":[{"startTime":"9:10 AM","endTime":"9:11 AM","title":"Message","summary":"Checked one message"}],"appSites":{"primary":"codex","secondary":null},"isBackupGenerated":false}',
        '/tmp/morning.mov', 0
      ),
      (
        '10:00 AM', '11:00 AM', ${ts(2026, 7, 9, 10, 0)}, ${ts(2026, 7, 9, 11, 0)},
        '2026-07-09', 'MCP implementation', 'Implemented the MCP server.', 'Work', 'Coding',
        'Built and tested the connector.', NULL, '/tmp/implementation.mov', 0
      ),
      (
        '12:00 PM', '12:15 PM', ${ts(2026, 7, 9, 12, 0)}, ${ts(2026, 7, 9, 12, 15)},
        '2026-07-09', 'Deleted card', 'Should be hidden.', 'Work', 'Hidden',
        'Should not be returned.', NULL, '/tmp/deleted.mov', 1
      );
      INSERT INTO observations (
        batch_id, start_ts, end_ts, observation, metadata, llm_model
      ) VALUES
      (
        1, ${ts(2026, 7, 8, 23, 30)}, ${ts(2026, 7, 8, 23, 45)},
        'Wrapped prior day work.', NULL, 'fixture'
      ),
      (
        2, ${ts(2026, 7, 9, 9, 0)}, ${ts(2026, 7, 9, 9, 5)},
        'Planned the MCP implementation.', NULL, 'fixture'
      ),
      (
        3, ${ts(2026, 7, 9, 10, 0)}, ${ts(2026, 7, 9, 10, 5)},
        'Implemented the MCP server.', NULL, 'fixture'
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
