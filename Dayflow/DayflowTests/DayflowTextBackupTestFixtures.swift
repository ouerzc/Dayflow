import Foundation
@testable import Dayflow

enum DayflowTextBackupTestFixtures {
  static let fixedCreatedAt = Date(timeIntervalSince1970: 1_783_468_800)

  static func temporaryStorage(testName: String = #function) throws -> (StorageManager, URL) {
    let root = FileManager.default.temporaryDirectory
      .appendingPathComponent("dayflow-backup-tests", isDirectory: true)
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    return (StorageManager(dayflowBaseDir: root, startSchedulers: false), root)
  }

  static func timelineCard(
    sourceRecordId: Int64? = 42,
    day: String = "2026-07-01",
    startTimestamp: String = "9:00 AM",
    endTimestamp: String = "9:30 AM",
    startTs: Int? = 1_783_488_000,
    endTs: Int? = 1_783_489_800,
    title: String = "Wrote migration plan",
    summary: String = "Drafted a compact data migration plan.",
    detailedSummary: String = "Reviewed the local data model and wrote the backup outline.",
    category: String = "Work",
    subcategory: String = "Planning"
  ) -> BackedUpTimelineCard {
    BackedUpTimelineCard(
      sourceRecordId: sourceRecordId,
      day: day,
      startTimestamp: startTimestamp,
      endTimestamp: endTimestamp,
      startTs: startTs,
      endTs: endTs,
      title: title,
      summary: summary,
      detailedSummary: detailedSummary,
      category: category,
      subcategory: subcategory,
      distractions: [
        BackedUpDistraction(
          startTime: "9:10 AM",
          endTime: "9:12 AM",
          title: "Checked chat",
          summary: "Briefly checked one message."
        )
      ],
      appSites: AppSites(primary: "xcode", secondary: "notes"),
      isBackupGenerated: false
    )
  }

  static func mediaLinkedSourceTimelineCard() -> TimelineCard {
    TimelineCard(
      recordId: 99,
      batchId: 7,
      startTimestamp: "10:00 AM",
      endTimestamp: "10:45 AM",
      category: "Work",
      subcategory: "Implementation",
      title: "Implemented backup export",
      summary: "Wrote JSON export logic.",
      detailedSummary: "Added portable text export code and validation.",
      day: "2026-07-02",
      distractions: [
        Distraction(
          startTime: "10:05 AM",
          endTime: "10:07 AM",
          title: "Opened recording",
          summary: "Reviewed a clip.",
          videoSummaryURL: "/Users/example/recordings/distraction.mp4"
        )
      ],
      videoSummaryURL: "/Users/example/recordings/main.mp4",
      otherVideoSummaryURLs: ["/Users/example/recordings/other.mov"],
      appSites: AppSites(primary: "xcode", secondary: nil),
      isBackupGenerated: false
    )
  }

  static func journalEntry(day: String = "2026-07-01") -> BackedUpJournalEntry {
    BackedUpJournalEntry(
      day: day,
      intentions: "Ship the text backup.",
      notes: "Keep media out of the package.",
      goals: "Make migration reliable.",
      reflections: "The export path is clear.",
      summary: "Worked on backup portability.",
      status: "complete",
      createdAt: fixedCreatedAt,
      updatedAt: fixedCreatedAt
    )
  }

  static func dailyStandup(standupDay: String = "2026-07-01") -> BackedUpDailyStandup {
    BackedUpDailyStandup(
      standupDay: standupDay,
      payloadJSON: #"{"today":"Implement import","blockers":[]}"#,
      createdAt: fixedCreatedAt,
      updatedAt: fixedCreatedAt
    )
  }

  static func validPackage(
    timelineCards: [BackedUpTimelineCard] = [timelineCard()],
    journalEntries: [BackedUpJournalEntry] = [journalEntry()],
    dailyStandups: [BackedUpDailyStandup] = [dailyStandup()]
  ) -> TextBackupPackage {
    let counts = BackupRecordCounts(
      timelineCardCount: timelineCards.count,
      journalEntryCount: journalEntries.count,
      dailyStandupCount: dailyStandups.count
    )

    return TextBackupPackage(
      createdAt: fixedCreatedAt,
      appVersion: "test",
      dateRange: BackupDateRange(startDay: "2026-07-01", endDay: "2026-07-02", dayCount: 2),
      counts: counts,
      timelineCards: timelineCards,
      journalEntries: journalEntries,
      dailyStandups: dailyStandups
    )
  }
}
