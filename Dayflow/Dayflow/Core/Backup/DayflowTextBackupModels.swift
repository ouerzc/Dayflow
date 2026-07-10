import Foundation

enum DayflowTextBackupConstants {
  static let formatIdentifier = "com.dayflow.text-backup"
  static let uniformTypeIdentifier = "com.dayflow.text-backup"
  static let fileExtension = "dayflowbackup"
  static let supportedSchemaVersion = 1
  static let textOnlyScope = "text-only"
}

struct TextBackupPackage: Codable {
  var format: String
  var schemaVersion: Int
  var createdAt: Date
  var appVersion: String?
  var backupScope: String
  var mediaIncluded: Bool
  var dateRange: BackupDateRange
  var counts: BackupRecordCounts
  var timelineCards: [BackedUpTimelineCard]
  var journalEntries: [BackedUpJournalEntry]
  var dailyStandups: [BackedUpDailyStandup]

  init(
    format: String = DayflowTextBackupConstants.formatIdentifier,
    schemaVersion: Int = DayflowTextBackupConstants.supportedSchemaVersion,
    createdAt: Date,
    appVersion: String?,
    backupScope: String = DayflowTextBackupConstants.textOnlyScope,
    mediaIncluded: Bool = false,
    dateRange: BackupDateRange,
    counts: BackupRecordCounts,
    timelineCards: [BackedUpTimelineCard],
    journalEntries: [BackedUpJournalEntry],
    dailyStandups: [BackedUpDailyStandup]
  ) {
    self.format = format
    self.schemaVersion = schemaVersion
    self.createdAt = createdAt
    self.appVersion = appVersion
    self.backupScope = backupScope
    self.mediaIncluded = mediaIncluded
    self.dateRange = dateRange
    self.counts = counts
    self.timelineCards = timelineCards
    self.journalEntries = journalEntries
    self.dailyStandups = dailyStandups
  }
}

struct BackupDateRange: Codable, Equatable {
  let startDay: String
  let endDay: String
  let dayCount: Int
}

struct BackupRecordCounts: Codable, Equatable {
  let timelineCardCount: Int
  let journalEntryCount: Int
  let dailyStandupCount: Int
  let totalTextRecordCount: Int

  init(
    timelineCardCount: Int,
    journalEntryCount: Int,
    dailyStandupCount: Int,
    totalTextRecordCount: Int? = nil
  ) {
    self.timelineCardCount = timelineCardCount
    self.journalEntryCount = journalEntryCount
    self.dailyStandupCount = dailyStandupCount
    self.totalTextRecordCount =
      totalTextRecordCount ?? timelineCardCount + journalEntryCount + dailyStandupCount
  }
}

struct BackedUpTimelineCard: Codable {
  let sourceRecordId: Int64?
  let day: String
  let startTimestamp: String
  let endTimestamp: String
  let startTs: Int?
  let endTs: Int?
  let title: String
  let summary: String
  let detailedSummary: String
  let category: String
  let subcategory: String
  let distractions: [BackedUpDistraction]?
  let appSites: AppSites?
  let isBackupGenerated: Bool?

  init(
    sourceRecordId: Int64? = nil,
    day: String,
    startTimestamp: String,
    endTimestamp: String,
    startTs: Int? = nil,
    endTs: Int? = nil,
    title: String,
    summary: String,
    detailedSummary: String,
    category: String,
    subcategory: String,
    distractions: [BackedUpDistraction]? = nil,
    appSites: AppSites? = nil,
    isBackupGenerated: Bool? = nil
  ) {
    self.sourceRecordId = sourceRecordId
    self.day = day
    self.startTimestamp = startTimestamp
    self.endTimestamp = endTimestamp
    self.startTs = startTs
    self.endTs = endTs
    self.title = title
    self.summary = summary
    self.detailedSummary = detailedSummary
    self.category = category
    self.subcategory = subcategory
    self.distractions = distractions
    self.appSites = appSites
    self.isBackupGenerated = isBackupGenerated
  }

  init(source: TimelineCard, startTs: Int? = nil, endTs: Int? = nil) {
    self.init(
      sourceRecordId: source.recordId,
      day: source.day,
      startTimestamp: source.startTimestamp,
      endTimestamp: source.endTimestamp,
      startTs: startTs,
      endTs: endTs,
      title: source.title,
      summary: source.summary,
      detailedSummary: source.detailedSummary,
      category: source.category,
      subcategory: source.subcategory,
      distractions: source.distractions?.compactMap(BackedUpDistraction.init(source:)),
      appSites: source.appSites,
      isBackupGenerated: source.isBackupGenerated
    )
  }
}

struct BackedUpDistraction: Codable, Equatable {
  let startTime: String
  let endTime: String
  let title: String
  let summary: String

  init(startTime: String, endTime: String, title: String, summary: String) {
    self.startTime = startTime
    self.endTime = endTime
    self.title = title
    self.summary = summary
  }

  init?(source: Distraction) {
    let title = source.title.trimmingCharacters(in: .whitespacesAndNewlines)
    let summary = source.summary.trimmingCharacters(in: .whitespacesAndNewlines)
    guard title.isEmpty == false || summary.isEmpty == false else { return nil }
    self.init(
      startTime: source.startTime,
      endTime: source.endTime,
      title: source.title,
      summary: source.summary
    )
  }
}

struct BackedUpJournalEntry: Codable, Equatable {
  let day: String
  let intentions: String?
  let notes: String?
  let goals: String?
  let reflections: String?
  let summary: String?
  let status: String
  let createdAt: Date?
  let updatedAt: Date?
}

struct BackedUpDailyStandup: Codable, Equatable {
  let standupDay: String
  let payloadJSON: String
  let createdAt: Date?
  let updatedAt: Date?
}

enum BackupRecordType: String, Codable {
  case timelineCard = "timeline-card"
  case journalEntry = "journal-entry"
  case dailyStandup = "daily-standup"
}

enum ImportConflictReason: String, Codable {
  case exactDuplicate = "exact-duplicate"
  case overlapDifferentContent = "overlap-different-content"
  case unsupportedVersion = "unsupported-version"
}

enum ImportConflictResolution: String, Codable {
  case skipImportedRecord = "skip-imported-record"
}

struct ImportConflict: Codable {
  let recordType: BackupRecordType
  let day: String
  let sourceIdentity: String
  let localIdentity: String
  let reason: ImportConflictReason
  let resolution: ImportConflictResolution
}

struct ImportPreview: Codable {
  let dateRange: BackupDateRange
  let counts: BackupRecordCounts
  let createdAt: Date
  let recordsToAdd: Int
  let exactDuplicatesToSkip: Int
  let conflictsToSkip: Int
  let unsupportedItems: Int
  let warnings: [String]
  let conflicts: [ImportConflict]

  init(
    dateRange: BackupDateRange,
    counts: BackupRecordCounts,
    createdAt: Date,
    recordsToAdd: Int,
    exactDuplicatesToSkip: Int,
    conflictsToSkip: Int,
    unsupportedItems: Int,
    warnings: [String],
    conflicts: [ImportConflict] = []
  ) {
    self.dateRange = dateRange
    self.counts = counts
    self.createdAt = createdAt
    self.recordsToAdd = recordsToAdd
    self.exactDuplicatesToSkip = exactDuplicatesToSkip
    self.conflictsToSkip = conflictsToSkip
    self.unsupportedItems = unsupportedItems
    self.warnings = warnings
    self.conflicts = conflicts
  }
}

struct ImportResult: Codable {
  let addedTimelineCards: Int
  let addedJournalEntries: Int
  let addedDailyStandups: Int
  let skippedDuplicates: Int
  let skippedConflicts: Int
  let rejectedItems: Int
  let importedDateRange: BackupDateRange
  let completedAt: Date

  var addedTotal: Int {
    addedTimelineCards + addedJournalEntries + addedDailyStandups
  }
}
