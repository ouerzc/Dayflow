import assert from "node:assert/strict";
import test from "node:test";
import { formatTimelineMarkdown } from "../src/formatter.js";
import type { TimelineCardResult } from "../src/types.js";

test("formatTimelineMarkdown renders timeline cards with summary and details", () => {
  const markdown = formatTimelineMarkdown({
    title: "Dayflow timeline - 2026-07-09",
    cards: [
      card({
        startTime: "9:00 AM",
        endTime: "9:30 AM",
        title: "Morning planning",
        summary: "Planned the MCP implementation.",
        detailedSummary: "Reviewed scope and tasks.",
      }),
      card({
        startTime: "10:00 AM",
        endTime: "11:00 AM",
        title: "MCP implementation",
        summary: "Implemented the connector.",
      }),
    ],
  });

  assert.match(markdown, /^## Dayflow timeline - 2026-07-09/);
  assert.match(markdown, /1\. \*\*9:00 AM - 9:30 AM - Morning planning\*\*/);
  assert.match(markdown, /Summary: Planned the MCP implementation\./);
  assert.match(markdown, /Details: Reviewed scope and tasks\./);
  assert.match(markdown, /2\. \*\*10:00 AM - 11:00 AM - MCP implementation\*\*/);
});

test("formatTimelineMarkdown renders an empty timeline clearly", () => {
  const markdown = formatTimelineMarkdown({
    title: "Dayflow timeline - 2026-07-09",
    cards: [],
  });

  assert.match(markdown, /No timeline activities were recorded/);
});

function card(overrides: Partial<TimelineCardResult>): TimelineCardResult {
  return {
    day: "2026-07-09",
    startTime: "",
    endTime: "",
    startTs: null,
    endTs: null,
    title: "",
    summary: "",
    category: "Work",
    subcategory: "",
    distractionsCount: 0,
    ...overrides,
  };
}
