import Foundation

enum DayflowTextBackupValidationError: Error, Equatable, LocalizedError {
  case invalidJSON
  case invalidFormat
  case unsupportedSchemaVersion
  case invalidScope
  case mediaIncluded
  case mediaPayloadIncluded
  case countMismatch
  case invalidDateRange
  case emptyPackage
  case invalidRecord(String)

  var errorDescription: String? {
    switch self {
    case .invalidJSON:
      return "This is not a valid Dayflow text backup."
    case .invalidFormat:
      return "This is not a valid Dayflow text backup."
    case .unsupportedSchemaVersion:
      return "This backup was created by an unsupported Dayflow version."
    case .invalidScope:
      return "This backup is not a text-only Dayflow backup."
    case .mediaIncluded, .mediaPayloadIncluded:
      return "This backup includes media references that cannot be imported."
    case .countMismatch:
      return "This backup has inconsistent record counts."
    case .invalidDateRange:
      return "This backup has an invalid date range."
    case .emptyPackage:
      return "This backup does not contain text records."
    case .invalidRecord:
      return "This backup contains an invalid text record."
    }
  }
}

enum DayflowTextBackupValidator {
  static func decodePackage(from data: Data) throws -> TextBackupPackage {
    try rejectForbiddenMediaPayloads(in: data)

    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601

    do {
      let package = try decoder.decode(TextBackupPackage.self, from: data)
      try validate(package)
      return package
    } catch let error as DayflowTextBackupValidationError {
      throw error
    } catch {
      throw DayflowTextBackupValidationError.invalidJSON
    }
  }

  static func validate(_ package: TextBackupPackage) throws {
    guard package.format == DayflowTextBackupConstants.formatIdentifier else {
      throw DayflowTextBackupValidationError.invalidFormat
    }
    guard package.schemaVersion == DayflowTextBackupConstants.supportedSchemaVersion else {
      throw DayflowTextBackupValidationError.unsupportedSchemaVersion
    }
    guard package.backupScope == DayflowTextBackupConstants.textOnlyScope else {
      throw DayflowTextBackupValidationError.invalidScope
    }
    guard package.mediaIncluded == false else {
      throw DayflowTextBackupValidationError.mediaIncluded
    }

    try validate(dateRange: package.dateRange)

    guard package.counts.timelineCardCount >= 0,
      package.counts.journalEntryCount >= 0,
      package.counts.dailyStandupCount >= 0,
      package.counts.totalTextRecordCount >= 0,
      package.counts.timelineCardCount == package.timelineCards.count,
      package.counts.journalEntryCount == package.journalEntries.count,
      package.counts.dailyStandupCount == package.dailyStandups.count,
      package.counts.totalTextRecordCount
        == package.counts.timelineCardCount + package.counts.journalEntryCount
        + package.counts.dailyStandupCount
    else {
      throw DayflowTextBackupValidationError.countMismatch
    }

    guard package.counts.totalTextRecordCount > 0 else {
      throw DayflowTextBackupValidationError.emptyPackage
    }

    try package.timelineCards.forEach(validate(timelineCard:))
    try package.journalEntries.forEach(validate(journalEntry:))
    try package.dailyStandups.forEach(validate(dailyStandup:))
  }

  static func validate(dateRange: BackupDateRange) throws {
    guard let expectedDayCount = inclusiveDayCount(
      startDay: dateRange.startDay,
      endDay: dateRange.endDay
    ),
      expectedDayCount > 0,
      expectedDayCount == dateRange.dayCount
    else {
      throw DayflowTextBackupValidationError.invalidDateRange
    }
  }

  static func inclusiveDayCount(startDay: String, endDay: String) -> Int? {
    guard let start = dayFormatter.date(from: startDay),
      let end = dayFormatter.date(from: endDay),
      start <= end
    else {
      return nil
    }

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
    let components = calendar.dateComponents([.day], from: start, to: end)
    guard let days = components.day else { return nil }
    return days + 1
  }

  static func isValidDayString(_ day: String) -> Bool {
    dayFormatter.date(from: day).map { dayFormatter.string(from: $0) == day } ?? false
  }

  private static func validate(timelineCard: BackedUpTimelineCard) throws {
    guard isValidDayString(timelineCard.day),
      timelineCard.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    else {
      throw DayflowTextBackupValidationError.invalidRecord("timeline-card")
    }

    let hasDisplayTimes =
      timelineCard.startTimestamp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
      && timelineCard.endTimestamp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    let hasBothTimestamps = timelineCard.startTs != nil && timelineCard.endTs != nil
    let hasOneTimestamp = timelineCard.startTs != nil || timelineCard.endTs != nil

    guard hasDisplayTimes || hasBothTimestamps, hasOneTimestamp == false || hasBothTimestamps else {
      throw DayflowTextBackupValidationError.invalidRecord("timeline-card")
    }

    if let startTs = timelineCard.startTs, let endTs = timelineCard.endTs, endTs < startTs {
      throw DayflowTextBackupValidationError.invalidRecord("timeline-card")
    }

    if let distractions = timelineCard.distractions {
      for distraction in distractions {
        let title = distraction.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let summary = distraction.summary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard title.isEmpty == false || summary.isEmpty == false else {
          throw DayflowTextBackupValidationError.invalidRecord("distraction")
        }
      }
    }
  }

  private static func validate(journalEntry: BackedUpJournalEntry) throws {
    guard isValidDayString(journalEntry.day), journalEntry.hasMeaningfulText else {
      throw DayflowTextBackupValidationError.invalidRecord("journal-entry")
    }
  }

  private static func validate(dailyStandup: BackedUpDailyStandup) throws {
    guard isValidDayString(dailyStandup.standupDay),
      dailyStandup.payloadJSON.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false,
      dailyStandup.payloadJSON.data(using: .utf8).flatMap({
        try? JSONSerialization.jsonObject(with: $0)
      }) != nil
    else {
      throw DayflowTextBackupValidationError.invalidRecord("daily-standup")
    }
  }

  private static func rejectForbiddenMediaPayloads(in data: Data) throws {
    let object: Any
    do {
      object = try JSONSerialization.jsonObject(with: data)
    } catch {
      throw DayflowTextBackupValidationError.invalidJSON
    }

    guard containsForbiddenMediaPayload(object) == false else {
      throw DayflowTextBackupValidationError.mediaPayloadIncluded
    }
  }

  private static func containsForbiddenMediaPayload(_ value: Any) -> Bool {
    if let dictionary = value as? [String: Any] {
      for (key, value) in dictionary {
        if isForbiddenMediaKey(key), hasMeaningfulMediaValue(value) {
          return true
        }
        if containsForbiddenMediaPayload(value) {
          return true
        }
      }
    } else if let array = value as? [Any] {
      return array.contains(where: containsForbiddenMediaPayload)
    }
    return false
  }

  private static func isForbiddenMediaKey(_ key: String) -> Bool {
    let normalized = key.lowercased()
    guard normalized != "mediaincluded" else { return false }
    return normalized == "videosummaryurl"
      || normalized == "othervideosummaryurls"
      || normalized.contains("screenshot")
      || normalized.contains("recording")
      || normalized.contains("thumbnail")
      || normalized.contains("timelapse")
  }

  private static func hasMeaningfulMediaValue(_ value: Any) -> Bool {
    if value is NSNull { return false }
    if let string = value as? String {
      return string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }
    if let array = value as? [Any] {
      return array.isEmpty == false
    }
    if let dictionary = value as? [String: Any] {
      return dictionary.isEmpty == false
    }
    return true
  }

  private static let dayFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    formatter.dateFormat = "yyyy-MM-dd"
    formatter.isLenient = false
    return formatter
  }()
}

private extension BackedUpJournalEntry {
  var hasMeaningfulText: Bool {
    [intentions, notes, goals, reflections, summary].contains { value in
      value?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }
  }
}
