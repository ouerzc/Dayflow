import { z } from "zod";
import { formatTimelineMarkdown } from "./formatter.js";
import { getDayflowWindow } from "./dayflowDates.js";
import { fetchObservations, fetchTimelineCards } from "./timelineRepository.js";
import type {
  ObservationQuery,
  ObservationResult,
  TimelineCardResult,
  TimelineFormat,
  TimelineQuery,
  ToolResult,
} from "./types.js";

export interface ToolResponse {
  [key: string]: unknown;
  content: Array<{ type: "text"; text: string }>;
  structuredContent?: Record<string, unknown>;
  isError?: boolean;
}

export const timelineInputSchema = z
  .object({
    date: z.string().optional(),
    startDate: z.string().optional(),
    endDate: z.string().optional(),
    includeDetailedSummary: z.boolean().optional(),
    format: z.enum(["json", "markdown"]).optional(),
    limit: z.number().int().positive().optional(),
  })
  .strict();

export const observationsInputSchema = z
  .object({
    date: z.string().optional(),
    startDate: z.string().optional(),
    endDate: z.string().optional(),
    limit: z.number().int().positive().optional(),
  })
  .strict();

export async function getTimelineTool(
  args: unknown,
  context: { dbPath: string }
): Promise<ToolResponse> {
  try {
    const query = timelineInputSchema.parse(args) satisfies TimelineQuery;
    const range = getDayflowWindow(query);
    const includeDetailedSummary = query.includeDetailedSummary ?? true;
    const format: TimelineFormat = query.format ?? "json";
    const items = await fetchTimelineCards(context.dbPath, range, {
      includeDetailedSummary,
      limit: query.limit,
    });
    const dayCount = new Set(items.map((item) => item.day)).size;
    const truncated = query.limit !== undefined && items.length >= query.limit;
    const result: ToolResult<TimelineCardResult> = {
      request: {
        mode: range.mode,
        date: range.date,
        startDate: range.mode === "range" ? range.startDate : null,
        endDate: range.mode === "range" ? range.endDate : null,
        includeDetailedSummary,
        format,
        limit: query.limit ?? null,
      },
      summary: timelineSummary(items.length, dateDescription(range), truncated),
      itemCount: items.length,
      dayCount,
      truncated,
      items,
    };

    if (format === "markdown") {
      result.markdown = formatTimelineMarkdown({
        title: `Dayflow timeline - ${dateDescription(range)}`,
        cards: items,
      });
    }

    return jsonResponse(result);
  } catch (error) {
    return errorResponse(error);
  }
}

export async function getObservationsTool(
  args: unknown,
  context: { dbPath: string }
): Promise<ToolResponse> {
  try {
    const query = observationsInputSchema.parse(args) satisfies ObservationQuery;
    const range = getDayflowWindow(query);
    const items = await fetchObservations(context.dbPath, range, { limit: query.limit });
    const dayCount = new Set(items.map((item) => item.day)).size;
    const truncated = query.limit !== undefined && items.length >= query.limit;
    const result: ToolResult<ObservationResult> = {
      request: {
        mode: range.mode,
        date: range.date,
        startDate: range.mode === "range" ? range.startDate : null,
        endDate: range.mode === "range" ? range.endDate : null,
        limit: query.limit ?? null,
      },
      summary: observationsSummary(items.length, dateDescription(range), dayCount, truncated),
      itemCount: items.length,
      dayCount,
      truncated,
      items,
    };

    return jsonResponse(result);
  } catch (error) {
    return errorResponse(error);
  }
}

function jsonResponse(result: unknown): ToolResponse {
  return {
    content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
    structuredContent: result as Record<string, unknown>,
  };
}

function errorResponse(error: unknown): ToolResponse {
  const message =
    error instanceof z.ZodError
      ? `Invalid request: ${error.issues.map((issue) => issue.message).join("; ")}`
      : error instanceof Error
        ? error.message
        : String(error);
  return {
    content: [{ type: "text", text: message }],
    isError: true,
  };
}

function timelineSummary(itemCount: number, description: string, truncated: boolean): string {
  const noun = itemCount === 1 ? "timeline card" : "timeline cards";
  const suffix = truncated ? " Result was limited by the requested limit." : "";
  return `Fetched ${itemCount} ${noun} for ${description}.${suffix}`;
}

function observationsSummary(
  itemCount: number,
  description: string,
  dayCount: number,
  truncated: boolean
): string {
  const noun = itemCount === 1 ? "observation" : "observations";
  const dayText = dayCount > 0 ? ` across ${dayCount} ${dayCount === 1 ? "day" : "days"}` : "";
  const suffix = truncated ? " Result was limited by the requested limit." : "";
  return `Fetched ${itemCount} ${noun} for ${description}${dayText}.${suffix}`;
}

function dateDescription(range: ReturnType<typeof getDayflowWindow>): string {
  return range.mode === "date" ? range.startDate : `${range.startDate} to ${range.endDate}`;
}
