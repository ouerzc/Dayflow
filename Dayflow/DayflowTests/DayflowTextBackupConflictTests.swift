import XCTest
@testable import Dayflow

final class DayflowTextBackupConflictTests: XCTestCase {
  func testImportingSamePackageTwiceSkipsExactDuplicates() throws {
    let (storage, root) = try DayflowTextBackupTestFixtures.temporaryStorage()
    defer { try? FileManager.default.removeItem(at: root) }

    let package = DayflowTextBackupTestFixtures.validPackage()
    _ = try storage.importTextBackupPackage(package)

    let preview = try storage.previewTextBackupImport(package)
    XCTAssertEqual(preview.recordsToAdd, 0)
    XCTAssertEqual(preview.exactDuplicatesToSkip, 3)
    XCTAssertEqual(preview.conflictsToSkip, 0)

    let result = try storage.importTextBackupPackage(package)
    XCTAssertEqual(result.addedTotal, 0)
    XCTAssertEqual(result.skippedDuplicates, 3)
    XCTAssertEqual(try storage.fetchBackupTimelineCards(startDay: "2026-07-01", endDay: "2026-07-01").count, 1)
  }

  func testSameIdentityDifferentContentPreservesLocalRecord() throws {
    let (storage, root) = try DayflowTextBackupTestFixtures.temporaryStorage()
    defer { try? FileManager.default.removeItem(at: root) }

    let local = DayflowTextBackupTestFixtures.validPackage()
    _ = try storage.importTextBackupPackage(local)

    let changed = DayflowTextBackupTestFixtures.validPackage(
      timelineCards: [
        DayflowTextBackupTestFixtures.timelineCard(title: "Changed title", summary: "Different text")
      ],
      journalEntries: [
        BackedUpJournalEntry(
          day: "2026-07-01",
          intentions: "Overwrite attempt",
          notes: nil,
          goals: nil,
          reflections: nil,
          summary: nil,
          status: "draft",
          createdAt: nil,
          updatedAt: nil
        )
      ],
      dailyStandups: [
        BackedUpDailyStandup(
          standupDay: "2026-07-01",
          payloadJSON: #"{"today":"Different"}"#,
          createdAt: nil,
          updatedAt: nil
        )
      ]
    )

    let preview = try storage.previewTextBackupImport(changed)
    XCTAssertEqual(preview.recordsToAdd, 0)
    XCTAssertEqual(preview.conflictsToSkip, 3)

    let result = try storage.importTextBackupPackage(changed)
    XCTAssertEqual(result.skippedConflicts, 3)
    XCTAssertEqual(try storage.fetchBackupTimelineCards(startDay: "2026-07-01", endDay: "2026-07-01").first?.title, "Wrote migration plan")
    XCTAssertEqual(storage.fetchJournalEntry(forDay: "2026-07-01")?.intentions, "Ship the text backup.")
  }

  func testCorruptOrMediaIncludingPackagesAreRejectedBeforeWrites() throws {
    let corrupt = Data("not-json".utf8)
    XCTAssertThrowsError(try DayflowTextBackupValidator.decodePackage(from: corrupt))

    let mediaJSON = Data(
      """
      {
        "format": "com.dayflow.text-backup",
        "schemaVersion": 1,
        "createdAt": "2026-07-08T09:00:00Z",
        "appVersion": "test",
        "backupScope": "text-only",
        "mediaIncluded": false,
        "dateRange": {"startDay": "2026-07-01", "endDay": "2026-07-01", "dayCount": 1},
        "counts": {"timelineCardCount": 1, "journalEntryCount": 0, "dailyStandupCount": 0, "totalTextRecordCount": 1},
        "timelineCards": [{"day": "2026-07-01", "startTimestamp": "9:00 AM", "endTimestamp": "9:30 AM", "title": "Bad", "summary": "", "detailedSummary": "", "category": "Work", "subcategory": "", "videoSummaryURL": "/tmp/video.mp4"}],
        "journalEntries": [],
        "dailyStandups": []
      }
      """.utf8
    )

    XCTAssertThrowsError(try DayflowTextBackupValidator.decodePackage(from: mediaJSON))
  }
}
