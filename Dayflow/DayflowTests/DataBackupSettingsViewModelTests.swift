import XCTest
@testable import Dayflow

@MainActor
final class DataBackupSettingsViewModelTests: XCTestCase {
  func testPreviewCancelAndConfirmImportStateTransitions() throws {
    let service = FakeDataBackupService()
    service.preview = ImportPreview(
      dateRange: BackupDateRange(startDay: "2026-07-01", endDay: "2026-07-02", dayCount: 2),
      counts: BackupRecordCounts(timelineCardCount: 1, journalEntryCount: 1, dailyStandupCount: 1),
      createdAt: DayflowTextBackupTestFixtures.fixedCreatedAt,
      recordsToAdd: 3,
      exactDuplicatesToSkip: 0,
      conflictsToSkip: 0,
      unsupportedItems: 0,
      warnings: []
    )

    let viewModel = DataBackupSettingsViewModel(
      service: service,
      saveURLProvider: { _ in nil },
      openURLProvider: { URL(fileURLWithPath: "/tmp/example.dayflowbackup") }
    )

    viewModel.selectBackupForImport()
    XCTAssertNotNil(viewModel.pendingImportPreview)
    XCTAssertEqual(viewModel.importStatusMessage, "This backup restores dates and text only. Videos and screenshots are not included.")

    viewModel.cancelImportPreview()
    XCTAssertNil(viewModel.pendingImportPreview)
    XCTAssertEqual(service.importCallCount, 0)

    viewModel.selectBackupForImport()
    viewModel.confirmImportPreview()
    XCTAssertEqual(service.importCallCount, 1)
    XCTAssertEqual(viewModel.importStatusMessage, "Imported 3 text records from 2026-07-01 to 2026-07-02.")
  }

  func testInvalidImportShowsSafetyMessageAndDoesNotWrite() throws {
    let service = FakeDataBackupService()
    service.previewError = DayflowTextBackupValidationError.invalidFormat

    let viewModel = DataBackupSettingsViewModel(
      service: service,
      saveURLProvider: { _ in nil },
      openURLProvider: { URL(fileURLWithPath: "/tmp/bad.dayflowbackup") }
    )

    viewModel.selectBackupForImport()

    XCTAssertNil(viewModel.pendingImportPreview)
    XCTAssertEqual(viewModel.importErrorMessage, "This is not a valid Dayflow text backup. Import failed. Your existing Dayflow data was not changed.")
    XCTAssertEqual(service.importCallCount, 0)
  }

  func testExportEmptyRangeShowsNoRecordsMessage() throws {
    let service = FakeDataBackupService()
    service.exportError = DayflowTextBackupServiceError.noTextRecords

    let viewModel = DataBackupSettingsViewModel(
      service: service,
      saveURLProvider: { _ in URL(fileURLWithPath: "/tmp/out.dayflowbackup") },
      openURLProvider: { nil }
    )

    viewModel.exportTextBackup()

    XCTAssertEqual(viewModel.exportErrorMessage, "No text records found for this range.")
  }
}

private final class FakeDataBackupService: DayflowTextBackupServicing {
  var preview: ImportPreview?
  var previewError: Error?
  var exportError: Error?
  var importCallCount = 0

  func makeExportPackage(startDay: String?, endDay: String?) throws -> TextBackupPackage {
    if let exportError { throw exportError }
    return DayflowTextBackupTestFixtures.validPackage()
  }

  func writePackage(_ package: TextBackupPackage, to url: URL) throws {}

  func loadImportPreview(from url: URL) throws -> (TextBackupPackage, ImportPreview) {
    if let previewError { throw previewError }
    return (DayflowTextBackupTestFixtures.validPackage(), preview!)
  }

  func importBackup(_ package: TextBackupPackage) throws -> ImportResult {
    importCallCount += 1
    return ImportResult(
      addedTimelineCards: 1,
      addedJournalEntries: 1,
      addedDailyStandups: 1,
      skippedDuplicates: 0,
      skippedConflicts: 0,
      rejectedItems: 0,
      importedDateRange: package.dateRange,
      completedAt: DayflowTextBackupTestFixtures.fixedCreatedAt
    )
  }
}
