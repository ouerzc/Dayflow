import type { TimelineCardResult } from "./types.js";

export function formatTimelineMarkdown(input: {
  title: string;
  cards: TimelineCardResult[];
}): string {
  const lines: string[] = [`## ${input.title}`, ""];

  if (input.cards.length === 0) {
    lines.push("_No timeline activities were recorded for this period._");
    return lines.join("\n");
  }

  input.cards.forEach((card, index) => {
    const timeRange =
      card.startTime.length > 0 || card.endTime.length > 0
        ? `${card.startTime} - ${card.endTime}`.trim()
        : "";
    const heading = timeRange.length > 0 ? `${timeRange} - ${card.title}` : card.title;
    lines.push(`${index + 1}. **${heading}**`);

    const metadata = [card.category, card.subcategory].filter((value) => value.length > 0);
    if (metadata.length > 0) {
      lines.push(`   - _${metadata.join(" / ")}_`);
    }

    if (card.summary.trim().length > 0) {
      lines.push(`   - Summary: ${normalizeWhitespace(card.summary)}`);
    }

    if (card.detailedSummary && card.detailedSummary.trim().length > 0) {
      lines.push(`   - Details: ${normalizeWhitespace(card.detailedSummary)}`);
    }

    lines.push("");
  });

  return lines.join("\n").trimEnd();
}

function normalizeWhitespace(value: string): string {
  return value
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean)
    .join(" ");
}
