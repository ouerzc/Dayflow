import Foundation
import GRDB

extension StorageManager {
  func fetchBackupAvailableDateRange() throws -> BackupDateRange? {
    try timedRead("fetchBackupAvailableDateRange") { db in
      var days: [String] = []

      days += try String.fetchAll(
        db,
        sql: """
              SELECT DISTINCT day
              FROM timeline_cards
              WHERE is_deleted = 0
                AND (
                  TRIM(COALESCE(title, '')) != ''
                  OR TRIM(COALESCE(summary, '')) != ''
                  OR TRIM(COALESCE(detailed_summary, '')) != ''
                )
          """)

      days += try String.fetchAll(
        db,
        sql: """
              SELECT DISTINCT day
              FROM journal_entries
              WHERE TRIM(COALESCE(intentions, '')) != ''
                 OR TRIM(COALESCE(notes, '')) != ''
                 OR TRIM(COALESCE(goals, '')) != ''
                 OR TRIM(COALESCE(reflections, '')) != ''
                 OR TRIM(COALESCE(summary, '')) != ''
          """)

      days += try String.fetchAll(
        db,
        sql: """
              SELECT DISTINCT standup_day
              FROM daily_standup_entries
              WHERE TRIM(COALESCE(payload_json, '')) != ''
          """)

      let sortedDays = days
        .filter(DayflowTextBackupValidator.isValidDayString)
        .sorted()

      guard let startDay = sortedDays.first, let endDay = sortedDays.last,
        let dayCount = DayflowTextBackupValidator.inclusiveDayCount(
          startDay: startDay,
          endDay: endDay
        )
      else {
        return nil
      }

      return BackupDateRange(startDay: startDay, endDay: endDay, dayCount: dayCount)
    }
  }

  func fetchBackupTimelineCards(startDay: String, endDay: String) throws -> [BackedUpTimelineCard] {
    try DayflowTextBackupValidator.validate(
      dateRange: BackupDateRange(
        startDay: startDay,
        endDay: endDay,
        dayCount: DayflowTextBackupValidator.inclusiveDayCount(startDay: startDay, endDay: endDay)
          ?? 0
      )
    )

    let decoder = JSONDecoder()
    return try timedRead("fetchBackupTimelineCards") { db in
      let rows = try Row.fetchAll(
        db,
        sql: """
              SELECT id, start, end, start_ts, end_ts, day, title, summary, category,
                     subcategory, detailed_summary, metadata
              FROM timeline_cards
              WHERE day >= ? AND day <= ?
                AND is_deleted = 0
                AND (
                  TRIM(COALESCE(title, '')) != ''
                  OR TRIM(COALESCE(summary, '')) != ''
                  OR TRIM(COALESCE(detailed_summary, '')) != ''
                )
              ORDER BY day ASC, start_ts ASC, start ASC, id ASC
          """,
        arguments: [startDay, endDay]
      )

      return rows.map { row in
        let metadata = decodeBackupTimelineMetadata(row["metadata"], decoder: decoder)
        return BackedUpTimelineCard(
          sourceRecordId: row["id"],
          day: row["day"] ?? "",
          startTimestamp: row["start"] ?? "",
          endTimestamp: row["end"] ?? "",
          startTs: row["start_ts"],
          endTs: row["end_ts"],
          title: row["title"] ?? "",
          summary: row["summary"] ?? "",
          detailedSummary: row["detailed_summary"] ?? "",
          category: row["category"] ?? "",
          subcategory: row["subcategory"] ?? "",
          distractions: metadata.distractions,
          appSites: metadata.appSites,
          isBackupGenerated: metadata.isBackupGenerated
        )
      }
    }
  }

  func fetchBackupJournalEntries(startDay: String, endDay: String) throws -> [BackedUpJournalEntry] {
    try timedRead("fetchBackupJournalEntries") { db in
      try Row.fetchAll(
        db,
        sql: """
              SELECT day, intentions, notes, goals, reflections, summary, status, created_at, updated_at
              FROM journal_entries
              WHERE day >= ? AND day <= ?
                AND (
                  TRIM(COALESCE(intentions, '')) != ''
                  OR TRIM(COALESCE(notes, '')) != ''
                  OR TRIM(COALESCE(goals, '')) != ''
                  OR TRIM(COALESCE(reflections, '')) != ''
                  OR TRIM(COALESCE(summary, '')) != ''
                )
              ORDER BY day ASC
          """,
        arguments: [startDay, endDay]
      ).map { row in
        BackedUpJournalEntry(
          day: row["day"] ?? "",
          intentions: row["intentions"],
          notes: row["notes"],
          goals: row["goals"],
          reflections: row["reflections"],
          summary: row["summary"],
          status: row["status"] ?? "draft",
          createdAt: row["created_at"],
          updatedAt: row["updated_at"]
        )
      }
    }
  }

  func fetchBackupDailyStandups(startDay: String, endDay: String) throws -> [BackedUpDailyStandup] {
    try timedRead("fetchBackupDailyStandups") { db in
      try Row.fetchAll(
        db,
        sql: """
              SELECT standup_day, payload_json, created_at, updated_at
              FROM daily_standup_entries
              WHERE standup_day >= ? AND standup_day <= ?
                AND TRIM(COALESCE(payload_json, '')) != ''
              ORDER BY standup_day ASC
          """,
        arguments: [startDay, endDay]
      ).map { row in
        BackedUpDailyStandup(
          standupDay: row["standup_day"] ?? "",
          payloadJSON: row["payload_json"] ?? "",
          createdAt: row["created_at"],
          updatedAt: row["updated_at"]
        )
      }
    }
  }

  func previewTextBackupImport(_ package: TextBackupPackage) throws -> ImportPreview {
    try DayflowTextBackupValidator.validate(package)
    let conflicts = try detectTextBackupConflicts(package)
    let duplicateCount = conflicts.filter { $0.reason == .exactDuplicate }.count
    let conflictCount = conflicts.filter { $0.reason != .exactDuplicate }.count
    let recordsToAdd = max(0, package.counts.totalTextRecordCount - duplicateCount - conflictCount)
    let warnings =
      conflictCount > 0
      ? ["Some local records already exist and were preserved."]
      : []

    return ImportPreview(
      dateRange: package.dateRange,
      counts: package.counts,
      createdAt: package.createdAt,
      recordsToAdd: recordsToAdd,
      exactDuplicatesToSkip: duplicateCount,
      conflictsToSkip: conflictCount,
      unsupportedItems: 0,
      warnings: warnings,
      conflicts: conflicts
    )
  }

  func importTextBackupPackage(_ package: TextBackupPackage) throws -> ImportResult {
    let preview = try previewTextBackupImport(package)
    let skippedTimeline = Set(
      preview.conflicts
        .filter { $0.recordType == .timelineCard }
        .map(\.sourceIdentity)
    )
    let skippedJournals = Set(
      preview.conflicts
        .filter { $0.recordType == .journalEntry }
        .map(\.sourceIdentity)
    )
    let skippedStandups = Set(
      preview.conflicts
        .filter { $0.recordType == .dailyStandup }
        .map(\.sourceIdentity)
    )

    var addedTimelineCards = 0
    var addedJournalEntries = 0
    var addedDailyStandups = 0

    try timedWrite("importTextBackupPackage") { db in
      let encoder = JSONEncoder()
      for card in package.timelineCards where skippedTimeline.contains(timelineIdentity(card)) == false {
        let metadataString = makeBackupTimelineMetadataString(card: card, encoder: encoder)
        try db.execute(
          sql: """
                INSERT INTO timeline_cards(
                    batch_id, start, end, start_ts, end_ts, day, title,
                    summary, category, subcategory, detailed_summary, metadata, video_summary_url
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
            """,
          arguments: [
            nil,
            card.startTimestamp,
            card.endTimestamp,
            card.startTs,
            card.endTs,
            card.day,
            card.title,
            card.summary,
            card.category,
            card.subcategory,
            card.detailedSummary,
            metadataString,
          ])
        addedTimelineCards += 1
      }

      for entry in package.journalEntries where skippedJournals.contains(journalIdentity(entry)) == false {
        let now = Date()
        try db.execute(
          sql: """
                INSERT INTO journal_entries(
                    day, intentions, notes, goals, reflections, summary, status, created_at, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
          arguments: [
            entry.day,
            entry.intentions,
            entry.notes,
            entry.goals,
            entry.reflections,
            entry.summary,
            sanitizedJournalStatus(entry.status),
            entry.createdAt ?? now,
            entry.updatedAt ?? entry.createdAt ?? now,
          ])
        addedJournalEntries += 1
      }

      for standup in package.dailyStandups where skippedStandups.contains(standupIdentity(standup)) == false {
        let now = Date()
        try db.execute(
          sql: """
                INSERT INTO daily_standup_entries(standup_day, payload_json, created_at, updated_at)
                VALUES (?, ?, ?, ?)
            """,
          arguments: [
            standup.standupDay,
            standup.payloadJSON,
            standup.createdAt ?? now,
            standup.updatedAt ?? standup.createdAt ?? now,
          ])
        addedDailyStandups += 1
      }
    }

    return ImportResult(
      addedTimelineCards: addedTimelineCards,
      addedJournalEntries: addedJournalEntries,
      addedDailyStandups: addedDailyStandups,
      skippedDuplicates: preview.exactDuplicatesToSkip,
      skippedConflicts: preview.conflictsToSkip,
      rejectedItems: preview.unsupportedItems,
      importedDateRange: package.dateRange,
      completedAt: Date()
    )
  }

  private func detectTextBackupConflicts(_ package: TextBackupPackage) throws -> [ImportConflict] {
    var conflicts: [ImportConflict] = []

    for imported in package.timelineCards {
      let localCards = try fetchBackupTimelineCards(startDay: imported.day, endDay: imported.day)
      let importedIdentity = timelineIdentity(imported)

      if let sameIdentity = localCards.first(where: { timelineIdentity($0) == importedIdentity }) {
        conflicts.append(
          ImportConflict(
            recordType: .timelineCard,
            day: imported.day,
            sourceIdentity: importedIdentity,
            localIdentity: timelineIdentity(sameIdentity),
            reason: sameTimelineText(imported, sameIdentity) ? .exactDuplicate : .overlapDifferentContent,
            resolution: .skipImportedRecord
          )
        )
        continue
      }

      if let overlapping = localCards.first(where: { timelineCardsOverlap(imported, $0) }) {
        conflicts.append(
          ImportConflict(
            recordType: .timelineCard,
            day: imported.day,
            sourceIdentity: importedIdentity,
            localIdentity: timelineIdentity(overlapping),
            reason: .overlapDifferentContent,
            resolution: .skipImportedRecord
          )
        )
      }
    }

    for imported in package.journalEntries {
      guard let local = try fetchBackupJournalEntries(startDay: imported.day, endDay: imported.day).first
      else { continue }
      conflicts.append(
        ImportConflict(
          recordType: .journalEntry,
          day: imported.day,
          sourceIdentity: journalIdentity(imported),
          localIdentity: journalIdentity(local),
          reason: sameJournalText(imported, local) ? .exactDuplicate : .overlapDifferentContent,
          resolution: .skipImportedRecord
        )
      )
    }

    for imported in package.dailyStandups {
      guard
        let local = try fetchBackupDailyStandups(
          startDay: imported.standupDay,
          endDay: imported.standupDay
        ).first
      else { continue }
      conflicts.append(
        ImportConflict(
          recordType: .dailyStandup,
          day: imported.standupDay,
          sourceIdentity: standupIdentity(imported),
          localIdentity: standupIdentity(local),
          reason: sameStandupText(imported, local) ? .exactDuplicate : .overlapDifferentContent,
          resolution: .skipImportedRecord
        )
      )
    }

    return conflicts
  }
}

private struct BackupTimelineMetadata {
  let distractions: [BackedUpDistraction]?
  let appSites: AppSites?
  let isBackupGenerated: Bool?
}

private func decodeBackupTimelineMetadata(_ metadataString: String?, decoder: JSONDecoder)
  -> BackupTimelineMetadata
{
  guard let metadataString, let data = metadataString.data(using: .utf8) else {
    return BackupTimelineMetadata(distractions: nil, appSites: nil, isBackupGenerated: nil)
  }

  if let metadata = try? decoder.decode(TimelineMetadata.self, from: data) {
    return BackupTimelineMetadata(
      distractions: metadata.distractions?.compactMap(BackedUpDistraction.init(source:)),
      appSites: metadata.appSites,
      isBackupGenerated: metadata.isBackupGenerated
    )
  }

  if let legacy = try? decoder.decode([Distraction].self, from: data) {
    return BackupTimelineMetadata(
      distractions: legacy.compactMap(BackedUpDistraction.init(source:)),
      appSites: nil,
      isBackupGenerated: nil
    )
  }

  return BackupTimelineMetadata(distractions: nil, appSites: nil, isBackupGenerated: nil)
}

private func makeBackupTimelineMetadataString(card: BackedUpTimelineCard, encoder: JSONEncoder)
  -> String?
{
  let distractions = card.distractions?.map {
    Distraction(
      startTime: $0.startTime,
      endTime: $0.endTime,
      title: $0.title,
      summary: $0.summary,
      videoSummaryURL: nil
    )
  }
  let metadata = TimelineMetadata(
    distractions: distractions,
    appSites: card.appSites,
    isBackupGenerated: card.isBackupGenerated,
    idle: nil
  )
  return (try? encoder.encode(metadata)).flatMap { String(data: $0, encoding: .utf8) }
}

private func timelineIdentity(_ card: BackedUpTimelineCard) -> String {
  if let startTs = card.startTs, let endTs = card.endTs {
    return "timeline|\(card.day)|ts:\(startTs)-\(endTs)"
  }
  return "timeline|\(card.day)|display:\(card.startTimestamp)-\(card.endTimestamp)"
}

private func journalIdentity(_ entry: BackedUpJournalEntry) -> String {
  "journal|\(entry.day)"
}

private func standupIdentity(_ standup: BackedUpDailyStandup) -> String {
  "standup|\(standup.standupDay)"
}

private func timelineCardsOverlap(_ lhs: BackedUpTimelineCard, _ rhs: BackedUpTimelineCard) -> Bool {
  guard lhs.day == rhs.day,
    let lhsStart = lhs.startTs,
    let lhsEnd = lhs.endTs,
    let rhsStart = rhs.startTs,
    let rhsEnd = rhs.endTs
  else {
    return false
  }
  return lhsStart < rhsEnd && rhsStart < lhsEnd
}

private func sameTimelineText(_ lhs: BackedUpTimelineCard, _ rhs: BackedUpTimelineCard) -> Bool {
  lhs.day == rhs.day
    && lhs.startTimestamp == rhs.startTimestamp
    && lhs.endTimestamp == rhs.endTimestamp
    && lhs.startTs == rhs.startTs
    && lhs.endTs == rhs.endTs
    && lhs.title == rhs.title
    && lhs.summary == rhs.summary
    && lhs.detailedSummary == rhs.detailedSummary
    && lhs.category == rhs.category
    && lhs.subcategory == rhs.subcategory
    && lhs.distractions == rhs.distractions
    && lhs.isBackupGenerated == rhs.isBackupGenerated
}

private func sameJournalText(_ lhs: BackedUpJournalEntry, _ rhs: BackedUpJournalEntry) -> Bool {
  lhs.day == rhs.day
    && lhs.intentions == rhs.intentions
    && lhs.notes == rhs.notes
    && lhs.goals == rhs.goals
    && lhs.reflections == rhs.reflections
    && lhs.summary == rhs.summary
    && sanitizedJournalStatus(lhs.status) == sanitizedJournalStatus(rhs.status)
}

private func sameStandupText(_ lhs: BackedUpDailyStandup, _ rhs: BackedUpDailyStandup) -> Bool {
  lhs.standupDay == rhs.standupDay && lhs.payloadJSON == rhs.payloadJSON
}

private func sanitizedJournalStatus(_ status: String) -> String {
  let knownStatuses = Set(["draft", "intentions_set", "complete"])
  return knownStatuses.contains(status) ? status : "draft"
}
