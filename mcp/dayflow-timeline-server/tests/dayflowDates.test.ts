import assert from "node:assert/strict";
import test from "node:test";
import { getDayflowWindow, timestampToDayflowDay } from "../src/dayflowDates.js";

test("getDayflowWindow maps a single day to local 04:00 through next day 04:00", () => {
  const window = getDayflowWindow({ date: "2026-07-09" });
  const from = new Date(window.fromTs * 1000);
  const to = new Date(window.toTs * 1000);

  assert.equal(window.mode, "date");
  assert.equal(window.date, "2026-07-09");
  assert.equal(window.startDate, "2026-07-09");
  assert.equal(window.endDate, "2026-07-09");
  assert.equal(from.getFullYear(), 2026);
  assert.equal(from.getMonth(), 6);
  assert.equal(from.getDate(), 9);
  assert.equal(from.getHours(), 4);
  assert.equal(from.getMinutes(), 0);
  assert.equal(to.getFullYear(), 2026);
  assert.equal(to.getMonth(), 6);
  assert.equal(to.getDate(), 10);
  assert.equal(to.getHours(), 4);
  assert.equal(to.getMinutes(), 0);
});

test("getDayflowWindow maps an inclusive range to 04:00 after the end date", () => {
  const window = getDayflowWindow({ startDate: "2026-07-08", endDate: "2026-07-09" });
  const to = new Date(window.toTs * 1000);

  assert.equal(window.mode, "range");
  assert.equal(window.date, null);
  assert.equal(window.startDate, "2026-07-08");
  assert.equal(window.endDate, "2026-07-09");
  assert.equal(to.getFullYear(), 2026);
  assert.equal(to.getMonth(), 6);
  assert.equal(to.getDate(), 10);
  assert.equal(to.getHours(), 4);
});

test("getDayflowWindow rejects invalid query combinations and date strings", () => {
  assert.throws(
    () => getDayflowWindow({ date: "2026-07-09", startDate: "2026-07-08", endDate: "2026-07-09" }),
    /Provide either date or startDate\/endDate/
  );
  assert.throws(() => getDayflowWindow({ startDate: "2026-07-09" }), /Provide either date or startDate\/endDate/);
  assert.throws(() => getDayflowWindow({ date: "2026-99-99" }), /Invalid date/);
  assert.throws(() => getDayflowWindow({ startDate: "2026-07-10", endDate: "2026-07-09" }), /endDate must be/);
});

test("timestampToDayflowDay applies the 04:00 local boundary", () => {
  const beforeBoundary = new Date(2026, 6, 10, 3, 59, 0);
  const atBoundary = new Date(2026, 6, 10, 4, 0, 0);

  assert.equal(timestampToDayflowDay(Math.floor(beforeBoundary.getTime() / 1000)), "2026-07-09");
  assert.equal(timestampToDayflowDay(Math.floor(atBoundary.getTime() / 1000)), "2026-07-10");
});
