import XCTest
@testable import Dayflow

final class StorageManagerDataBackupTests: XCTestCase {
  func testImportsAndExportsTextRecordsByDateRange() throws {
    let (storage, root) = try DayflowTextBackupTestFixtures.temporaryStorage()
    defer { try? FileManager.default.removeItem(at: root) }

    let package = DayflowTextBackupTestFixtures.validPackage(
      timelineCards: [
        DayflowTextBackupTestFixtures.timelineCard(day: "2026-07-01"),
        DayflowTextBackupTestFixtures.timelineCard(
          day: "2026-07-03",
          startTs: 1_783_660_800,
          endTs: 1_783_662_600,
          title: "Outside range"
        ),
      ],
      journalEntries: [
        DayflowTextBackupTestFixtures.journalEntry(day: "2026-07-01"),
        DayflowTextBackupTestFixtures.journalEntry(day: "2026-07-03"),
      ],
      dailyStandups: [
        DayflowTextBackupTestFixtures.dailyStandup(standupDay: "2026-07-01"),
        DayflowTextBackupTestFixtures.dailyStandup(standupDay: "2026-07-03"),
      ]
    )

    _ = try storage.importTextBackupPackage(package)

    let timelineCards = try storage.fetchBackupTimelineCards(startDay: "2026-07-01", endDay: "2026-07-02")
    let journals = try storage.fetchBackupJournalEntries(startDay: "2026-07-01", endDay: "2026-07-02")
    let standups = try storage.fetchBackupDailyStandups(startDay: "2026-07-01", endDay: "2026-07-02")

    XCTAssertEqual(timelineCards.map(\.title), ["Wrote migration plan"])
    XCTAssertEqual(journals.map(\.day), ["2026-07-01"])
    XCTAssertEqual(standups.map(\.standupDay), ["2026-07-01"])
  }

  func testTransactionalImportInsertsTimelineJournalAndStandup() throws {
    let (storage, root) = try DayflowTextBackupTestFixtures.temporaryStorage()
    defer { try? FileManager.default.removeItem(at: root) }

    let result = try storage.importTextBackupPackage(DayflowTextBackupTestFixtures.validPackage())

    XCTAssertEqual(result.addedTimelineCards, 1)
    XCTAssertEqual(result.addedJournalEntries, 1)
    XCTAssertEqual(result.addedDailyStandups, 1)
    XCTAssertEqual(storage.fetchJournalEntry(forDay: "2026-07-01")?.intentions, "Ship the text backup.")
    XCTAssertEqual(storage.fetchDailyStandup(forDay: "2026-07-01")?.payloadJSON, #"{"today":"Implement import","blockers":[]}"#)
  }
}
