import Foundation

enum DayflowTextBackupServiceError: Error, Equatable, LocalizedError {
  case noTextRecords
  case invalidDateRange

  var errorDescription: String? {
    switch self {
    case .noTextRecords:
      return "No text records found for this range."
    case .invalidDateRange:
      return "Start date must be on or before end date."
    }
  }
}

protocol DayflowTextBackupServicing {
  func makeExportPackage(startDay: String?, endDay: String?) throws -> TextBackupPackage
  func writePackage(_ package: TextBackupPackage, to url: URL) throws
  func loadImportPreview(from url: URL) throws -> (TextBackupPackage, ImportPreview)
  func importBackup(_ package: TextBackupPackage) throws -> ImportResult
}

final class DayflowTextBackupService: DayflowTextBackupServicing {
  private let storage: StorageManager
  private let appVersionProvider: () -> String?

  init(
    storage: StorageManager = .shared,
    appVersionProvider: @escaping () -> String? = {
      Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
  ) {
    self.storage = storage
    self.appVersionProvider = appVersionProvider
  }

  func makePackage(
    startDay: String,
    endDay: String,
    timelineCards: [BackedUpTimelineCard],
    journalEntries: [BackedUpJournalEntry],
    dailyStandups: [BackedUpDailyStandup],
    createdAt: Date = Date()
  ) throws -> TextBackupPackage {
    guard let dayCount = DayflowTextBackupValidator.inclusiveDayCount(
      startDay: startDay,
      endDay: endDay
    ) else {
      throw DayflowTextBackupServiceError.invalidDateRange
    }

    let counts = BackupRecordCounts(
      timelineCardCount: timelineCards.count,
      journalEntryCount: journalEntries.count,
      dailyStandupCount: dailyStandups.count
    )

    guard counts.totalTextRecordCount > 0 else {
      throw DayflowTextBackupServiceError.noTextRecords
    }

    let package = TextBackupPackage(
      createdAt: createdAt,
      appVersion: appVersionProvider(),
      dateRange: BackupDateRange(startDay: startDay, endDay: endDay, dayCount: dayCount),
      counts: counts,
      timelineCards: timelineCards,
      journalEntries: journalEntries,
      dailyStandups: dailyStandups
    )
    try DayflowTextBackupValidator.validate(package)
    return package
  }

  func makeExportPackage(startDay: String?, endDay: String?) throws -> TextBackupPackage {
    let range: BackupDateRange
    if let startDay, let endDay {
      guard let dayCount = DayflowTextBackupValidator.inclusiveDayCount(
        startDay: startDay,
        endDay: endDay
      ) else {
        throw DayflowTextBackupServiceError.invalidDateRange
      }
      range = BackupDateRange(startDay: startDay, endDay: endDay, dayCount: dayCount)
    } else {
      guard let availableRange = try storage.fetchBackupAvailableDateRange() else {
        throw DayflowTextBackupServiceError.noTextRecords
      }
      range = availableRange
    }

    let timelineCards = try storage.fetchBackupTimelineCards(
      startDay: range.startDay,
      endDay: range.endDay
    )
    let journalEntries = try storage.fetchBackupJournalEntries(
      startDay: range.startDay,
      endDay: range.endDay
    )
    let dailyStandups = try storage.fetchBackupDailyStandups(
      startDay: range.startDay,
      endDay: range.endDay
    )

    return try makePackage(
      startDay: range.startDay,
      endDay: range.endDay,
      timelineCards: timelineCards,
      journalEntries: journalEntries,
      dailyStandups: dailyStandups
    )
  }

  func encodePackage(_ package: TextBackupPackage) throws -> Data {
    try DayflowTextBackupValidator.validate(package)
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    return try encoder.encode(package)
  }

  func decodePackage(from data: Data) throws -> TextBackupPackage {
    try DayflowTextBackupValidator.decodePackage(from: data)
  }

  func writePackage(_ package: TextBackupPackage, to url: URL) throws {
    let data = try encodePackage(package)
    try data.write(to: url, options: [.atomic])
  }

  @discardableResult
  func exportBackup(startDay: String, endDay: String, to url: URL) throws -> TextBackupPackage {
    let package = try makeExportPackage(startDay: startDay, endDay: endDay)
    try writePackage(package, to: url)
    return package
  }

  func loadImportPreview(from url: URL) throws -> (TextBackupPackage, ImportPreview) {
    let data = try Data(contentsOf: url)
    let package = try decodePackage(from: data)
    let preview = try previewImport(package)
    return (package, preview)
  }

  func previewImport(_ package: TextBackupPackage) throws -> ImportPreview {
    try DayflowTextBackupValidator.validate(package)
    return try storage.previewTextBackupImport(package)
  }

  func importBackup(_ package: TextBackupPackage) throws -> ImportResult {
    try DayflowTextBackupValidator.validate(package)
    return try storage.importTextBackupPackage(package)
  }
}
