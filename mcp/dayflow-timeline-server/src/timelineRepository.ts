import type {
  AppSites,
  NormalizedDateRange,
  ObservationResult,
  TimelineCardResult,
} from "./types.js";
import { formatLocalTime, timestampToDayflowDay } from "./dayflowDates.js";
import { queryJson } from "./sqlite.js";

export async function fetchTimelineCards(
  dbPath: string,
  range: NormalizedDateRange,
  options: { includeDetailedSummary: boolean; limit?: number }
): Promise<TimelineCardResult[]> {
  const limitClause = limitSql(options.limit);
  const rows = await queryJson(
    dbPath,
    `
      SELECT id, start, end, start_ts, end_ts, day, title, summary, category,
             subcategory, detailed_summary, metadata
      FROM timeline_cards
      WHERE ((start_ts < ${range.toTs} AND end_ts > ${range.fromTs})
         OR (start_ts >= ${range.fromTs} AND start_ts < ${range.toTs}))
        AND COALESCE(is_deleted, 0) = 0
      ORDER BY start_ts ASC, start ASC
      ${limitClause}
    `
  );

  return rows.map((row) => mapTimelineCard(row, options.includeDetailedSummary));
}

export async function fetchObservations(
  dbPath: string,
  range: NormalizedDateRange,
  options: { limit?: number }
): Promise<ObservationResult[]> {
  const limitClause = limitSql(options.limit);
  const rows = await queryJson(
    dbPath,
    `
      SELECT start_ts, end_ts, observation
      FROM observations
      WHERE (start_ts < ${range.toTs} AND end_ts > ${range.fromTs})
         OR (start_ts >= ${range.fromTs} AND start_ts < ${range.toTs})
      ORDER BY start_ts ASC
      ${limitClause}
    `
  );

  return rows.map(mapObservation);
}

interface TimelineRow {
  start?: unknown;
  end?: unknown;
  start_ts?: unknown;
  end_ts?: unknown;
  day?: unknown;
  title?: unknown;
  summary?: unknown;
  category?: unknown;
  subcategory?: unknown;
  detailed_summary?: unknown;
  metadata?: unknown;
}

interface TimelineMetadata {
  distractions?: unknown;
  appSites?: AppSites;
}

function mapTimelineCard(row: unknown, includeDetailedSummary: boolean): TimelineCardResult {
  const record = asRow(row);
  const metadata = parseMetadata(stringValue(record.metadata));
  const result: TimelineCardResult = {
    day: stringValue(record.day),
    startTime: stringValue(record.start),
    endTime: stringValue(record.end),
    startTs: nullableNumber(record.start_ts),
    endTs: nullableNumber(record.end_ts),
    title: stringValue(record.title),
    summary: stringValue(record.summary),
    category: stringValue(record.category),
    subcategory: stringValue(record.subcategory),
    distractionsCount: Array.isArray(metadata.distractions) ? metadata.distractions.length : 0,
  };

  if (metadata.appSites) {
    result.appSites = {
      primary: metadata.appSites.primary ?? null,
      secondary: metadata.appSites.secondary ?? null,
    };
  }

  const detailedSummary = stringValue(record.detailed_summary);
  if (includeDetailedSummary && detailedSummary.length > 0) {
    result.detailedSummary = detailedSummary;
  }

  return result;
}

function mapObservation(row: unknown): ObservationResult {
  const record = asObservationRow(row);
  const startTs = numberValue(record.start_ts);
  const endTs = numberValue(record.end_ts);
  return {
    day: timestampToDayflowDay(startTs),
    startTime: formatLocalTime(startTs),
    endTime: formatLocalTime(endTs),
    startTs,
    endTs,
    observation: stringValue(record.observation),
  };
}

interface ObservationRow {
  start_ts?: unknown;
  end_ts?: unknown;
  observation?: unknown;
}

function asObservationRow(row: unknown): ObservationRow {
  return row && typeof row === "object" ? (row as ObservationRow) : {};
}

function parseMetadata(metadata: string): TimelineMetadata {
  if (metadata.length === 0) {
    return {};
  }

  try {
    const parsed: unknown = JSON.parse(metadata);
    if (Array.isArray(parsed)) {
      return { distractions: parsed };
    }
    if (parsed && typeof parsed === "object") {
      return parsed as TimelineMetadata;
    }
  } catch {
    return {};
  }

  return {};
}

function asRow(row: unknown): TimelineRow {
  return row && typeof row === "object" ? (row as TimelineRow) : {};
}

function stringValue(value: unknown): string {
  return typeof value === "string" ? value : value == null ? "" : String(value);
}

function nullableNumber(value: unknown): number | null {
  if (typeof value === "number" && Number.isFinite(value)) {
    return value;
  }
  if (typeof value === "string" && value.trim().length > 0) {
    const parsed = Number(value);
    return Number.isFinite(parsed) ? parsed : null;
  }
  return null;
}

function numberValue(value: unknown): number {
  return nullableNumber(value) ?? 0;
}

function limitSql(limit: number | undefined): string {
  if (limit === undefined) {
    return "";
  }
  const normalized = Math.floor(limit);
  return Number.isFinite(normalized) && normalized > 0 ? `LIMIT ${normalized}` : "";
}
