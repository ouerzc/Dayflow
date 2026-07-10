import type { NormalizedDateRange } from "./types.js";

export function getDayflowWindow(_query: {
  date?: string;
  startDate?: string;
  endDate?: string;
}): NormalizedDateRange {
  const query = _query;
  const hasDate = hasValue(query.date);
  const hasStart = hasValue(query.startDate);
  const hasEnd = hasValue(query.endDate);

  if (hasDate === hasStart || hasDate === hasEnd || hasStart !== hasEnd) {
    throw new Error("Provide either date or startDate/endDate, but not both.");
  }

  if (hasDate) {
    const day = parseDay(query.date);
    const from = localBoundary(day);
    const to = addDays(from, 1);
    return {
      mode: "date",
      date: query.date!,
      startDate: query.date!,
      endDate: query.date!,
      fromTs: seconds(from),
      toTs: seconds(to),
    };
  }

  const startDay = parseDay(query.startDate);
  const endDay = parseDay(query.endDate);
  const startBoundary = localBoundary(startDay);
  const endBoundary = localBoundary(endDay);

  if (endBoundary.getTime() < startBoundary.getTime()) {
    throw new Error("endDate must be greater than or equal to startDate.");
  }

  return {
    mode: "range",
    date: null,
    startDate: query.startDate!,
    endDate: query.endDate!,
    fromTs: seconds(startBoundary),
    toTs: seconds(addDays(endBoundary, 1)),
  };
}

export function timestampToDayflowDay(_timestampSeconds: number): string {
  const date = new Date(_timestampSeconds * 1000);
  const adjusted =
    date.getHours() < 4
      ? new Date(date.getFullYear(), date.getMonth(), date.getDate() - 1)
      : new Date(date.getFullYear(), date.getMonth(), date.getDate());
  return formatLocalDay(adjusted);
}

export function formatLocalTime(timestampSeconds: number): string {
  return new Intl.DateTimeFormat("en-US", {
    hour: "numeric",
    minute: "2-digit",
    hour12: true,
  }).format(new Date(timestampSeconds * 1000));
}

function hasValue(value: string | undefined): boolean {
  return typeof value === "string" && value.trim().length > 0;
}

function parseDay(value: string | undefined): Date {
  if (!value || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    throw new Error(`Invalid date '${value ?? ""}'. Expected YYYY-MM-DD.`);
  }

  const [yearText, monthText, dayText] = value.split("-");
  const year = Number(yearText);
  const month = Number(monthText);
  const day = Number(dayText);
  const date = new Date(year, month - 1, day);

  if (
    date.getFullYear() !== year ||
    date.getMonth() !== month - 1 ||
    date.getDate() !== day
  ) {
    throw new Error(`Invalid date '${value}'. Expected a real YYYY-MM-DD date.`);
  }

  return date;
}

function localBoundary(day: Date): Date {
  return new Date(day.getFullYear(), day.getMonth(), day.getDate(), 4, 0, 0, 0);
}

function addDays(date: Date, days: number): Date {
  return new Date(
    date.getFullYear(),
    date.getMonth(),
    date.getDate() + days,
    date.getHours(),
    date.getMinutes(),
    date.getSeconds(),
    date.getMilliseconds()
  );
}

function seconds(date: Date): number {
  return Math.floor(date.getTime() / 1000);
}

function formatLocalDay(date: Date): string {
  const year = date.getFullYear();
  const month = `${date.getMonth() + 1}`.padStart(2, "0");
  const day = `${date.getDate()}`.padStart(2, "0");
  return `${year}-${month}-${day}`;
}
