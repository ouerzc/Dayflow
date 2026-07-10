export type QueryMode = "date" | "range";

export type TimelineFormat = "json" | "markdown";

export interface TimelineQuery {
  date?: string;
  startDate?: string;
  endDate?: string;
  includeDetailedSummary?: boolean;
  format?: TimelineFormat;
  limit?: number;
}

export interface ObservationQuery {
  date?: string;
  startDate?: string;
  endDate?: string;
  limit?: number;
}

export interface NormalizedDateRange {
  mode: QueryMode;
  date: string | null;
  startDate: string;
  endDate: string;
  fromTs: number;
  toTs: number;
}

export interface AppSites {
  primary: string | null;
  secondary: string | null;
}

export interface TimelineCardResult {
  day: string;
  startTime: string;
  endTime: string;
  startTs: number | null;
  endTs: number | null;
  title: string;
  summary: string;
  category: string;
  subcategory: string;
  distractionsCount: number;
  appSites?: AppSites;
  detailedSummary?: string;
}

export interface ObservationResult {
  day: string;
  startTime: string;
  endTime: string;
  startTs: number;
  endTs: number;
  observation: string;
}

export interface ToolResult<TItem> {
  request: Record<string, unknown>;
  summary: string;
  itemCount: number;
  dayCount: number;
  truncated: boolean;
  items: TItem[];
  markdown?: string;
}
