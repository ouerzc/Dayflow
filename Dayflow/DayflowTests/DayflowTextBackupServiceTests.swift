import XCTest
@testable import Dayflow

final class DayflowTextBackupServiceTests: XCTestCase {
  func testExportPackageEncodesCountsDateRangeAndExcludesMedia() throws {
    let service = DayflowTextBackupService(appVersionProvider: { "2.0-test" })
    let mediaLinkedCard = DayflowTextBackupTestFixtures.mediaLinkedSourceTimelineCard()
    let textOnlyCard = BackedUpTimelineCard(source: mediaLinkedCard, startTs: 1_783_574_400, endTs: 1_783_577_100)

    let package = try service.makePackage(
      startDay: "2026-07-01",
      endDay: "2026-07-02",
      timelineCards: [textOnlyCard],
      journalEntries: [DayflowTextBackupTestFixtures.journalEntry()],
      dailyStandups: [DayflowTextBackupTestFixtures.dailyStandup()],
      createdAt: DayflowTextBackupTestFixtures.fixedCreatedAt
    )

    XCTAssertEqual(package.format, DayflowTextBackupConstants.formatIdentifier)
    XCTAssertEqual(package.schemaVersion, DayflowTextBackupConstants.supportedSchemaVersion)
    XCTAssertEqual(package.backupScope, DayflowTextBackupConstants.textOnlyScope)
    XCTAssertFalse(package.mediaIncluded)
    XCTAssertEqual(package.dateRange, BackupDateRange(startDay: "2026-07-01", endDay: "2026-07-02", dayCount: 2))
    XCTAssertEqual(package.counts.totalTextRecordCount, 3)

    let data = try service.encodePackage(package)
    let json = String(decoding: data, as: UTF8.self)
    XCTAssertFalse(json.contains("videoSummaryURL"))
    XCTAssertFalse(json.contains("otherVideoSummaryURLs"))
    XCTAssertFalse(json.contains(".mp4"))
    XCTAssertFalse(json.contains(".mov"))

    let decoded = try service.decodePackage(from: data)
    XCTAssertEqual(decoded.counts, package.counts)
    XCTAssertEqual(decoded.timelineCards.first?.title, "Implemented backup export")
  }

  func testRejectsInvalidFormatAndMediaIncludedBeforeImport() throws {
    var package = DayflowTextBackupTestFixtures.validPackage()
    package.format = "not-dayflow"
    XCTAssertThrowsError(try DayflowTextBackupValidator.validate(package))

    package = DayflowTextBackupTestFixtures.validPackage()
    package.mediaIncluded = true
    XCTAssertThrowsError(try DayflowTextBackupValidator.validate(package))
  }

  func testWritingPackageCreatesDayflowBackupFileWithoutMediaPayloads() throws {
    let service = DayflowTextBackupService(appVersionProvider: { "2.0-test" })
    let package = try service.makePackage(
      startDay: "2026-07-02",
      endDay: "2026-07-02",
      timelineCards: [
        BackedUpTimelineCard(
          source: DayflowTextBackupTestFixtures.mediaLinkedSourceTimelineCard(),
          startTs: 1_783_574_400,
          endTs: 1_783_577_100
        )
      ],
      journalEntries: [],
      dailyStandups: [],
      createdAt: DayflowTextBackupTestFixtures.fixedCreatedAt
    )

    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString)
      .appendingPathExtension(DayflowTextBackupConstants.fileExtension)
    defer { try? FileManager.default.removeItem(at: url) }

    try service.writePackage(package, to: url)

    XCTAssertEqual(url.pathExtension, DayflowTextBackupConstants.fileExtension)
    let json = try String(contentsOf: url, encoding: .utf8)
    XCTAssertTrue(json.contains(DayflowTextBackupConstants.formatIdentifier))
    XCTAssertFalse(json.contains("videoSummaryURL"))
    XCTAssertFalse(json.contains("otherVideoSummaryURLs"))
    XCTAssertFalse(json.localizedCaseInsensitiveContains("\"screenshot"))
    XCTAssertFalse(json.localizedCaseInsensitiveContains("\"recording"))
    XCTAssertFalse(json.localizedCaseInsensitiveContains("\"thumbnail"))
    XCTAssertFalse(json.localizedCaseInsensitiveContains("\"timelapse"))
    XCTAssertFalse(json.contains(".mp4"))
    XCTAssertFalse(json.contains(".mov"))

    let decoded = try service.decodePackage(from: Data(contentsOf: url))
    XCTAssertEqual(decoded.counts.totalTextRecordCount, 1)
  }

  func testPreviewAndImportValidBackupIntoEmptyStore() throws {
    let (storage, root) = try DayflowTextBackupTestFixtures.temporaryStorage()
    defer { try? FileManager.default.removeItem(at: root) }

    let service = DayflowTextBackupService(storage: storage)
    let package = DayflowTextBackupTestFixtures.validPackage()

    let preview = try service.previewImport(package)
    XCTAssertEqual(preview.recordsToAdd, 3)
    XCTAssertEqual(preview.exactDuplicatesToSkip, 0)
    XCTAssertEqual(preview.conflictsToSkip, 0)

    let result = try service.importBackup(package)
    XCTAssertEqual(result.addedTimelineCards, 1)
    XCTAssertEqual(result.addedJournalEntries, 1)
    XCTAssertEqual(result.addedDailyStandups, 1)
    XCTAssertEqual(result.skippedDuplicates, 0)
    XCTAssertEqual(result.skippedConflicts, 0)
  }
}
