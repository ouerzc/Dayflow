import AppKit
import Foundation
import UniformTypeIdentifiers

enum DataBackupExportScope: String, CaseIterable, Identifiable {
  case selectedRange
  case allTextRecords

  var id: String { rawValue }

  var title: String {
    switch self {
    case .selectedRange: return "Selected range"
    case .allTextRecords: return "All text records"
    }
  }
}

@MainActor
final class DataBackupSettingsViewModel: ObservableObject {
  typealias SaveURLProvider = (_ defaultFileName: String) -> URL?
  typealias OpenURLProvider = () -> URL?

  @Published var exportScope: DataBackupExportScope = .selectedRange
  @Published var exportStartDate: Date = timelineDisplayDate(from: Date())
  @Published var exportEndDate: Date = timelineDisplayDate(from: Date())
  @Published var isExportingBackup = false
  @Published var exportStatusMessage: String?
  @Published var exportErrorMessage: String?

  @Published var isImportingBackup = false
  @Published var importStatusMessage: String?
  @Published var importErrorMessage: String?
  @Published var pendingImportPreview: ImportPreview?

  private var pendingImportPackage: TextBackupPackage?
  private let service: DayflowTextBackupServicing
  private let saveURLProvider: SaveURLProvider
  private let openURLProvider: OpenURLProvider

  init(
    service: DayflowTextBackupServicing = DayflowTextBackupService(),
    saveURLProvider: @escaping SaveURLProvider = DataBackupSettingsViewModel.presentSavePanel,
    openURLProvider: @escaping OpenURLProvider = DataBackupSettingsViewModel.presentOpenPanel
  ) {
    self.service = service
    self.saveURLProvider = saveURLProvider
    self.openURLProvider = openURLProvider
  }

  func synchronizeSelectedRange(startDate: Date, endDate: Date) {
    exportStartDate = timelineDisplayDate(from: startDate)
    exportEndDate = timelineDisplayDate(from: endDate)
  }

  func exportTextBackup() {
    guard !isExportingBackup else { return }

    let selectedStartDay = DateFormatter.yyyyMMdd.string(from: timelineDisplayDate(from: exportStartDate))
    let selectedEndDay = DateFormatter.yyyyMMdd.string(from: timelineDisplayDate(from: exportEndDate))

    guard exportScope == .allTextRecords || selectedStartDay <= selectedEndDay else {
      exportStatusMessage = nil
      exportErrorMessage = "Start date must be on or before end date."
      return
    }

    isExportingBackup = true
    exportStatusMessage = nil
    exportErrorMessage = nil

    do {
      let package = try service.makeExportPackage(
        startDay: exportScope == .selectedRange ? selectedStartDay : nil,
        endDay: exportScope == .selectedRange ? selectedEndDay : nil
      )
      guard let url = saveURLProvider(defaultExportFileName(for: package.dateRange)) else {
        exportErrorMessage = "Export canceled"
        isExportingBackup = false
        return
      }

      try service.writePackage(package, to: url)
      exportStatusMessage =
        "Exported \(package.counts.totalTextRecordCount) text records from \(package.dateRange.startDay) to \(package.dateRange.endDay). Videos and screenshots were not included."
      exportErrorMessage = nil
      captureExportAnalytics(package: package, success: true)
    } catch DayflowTextBackupServiceError.noTextRecords {
      exportStatusMessage = nil
      exportErrorMessage = "No text records found for this range."
      captureExportAnalytics(package: nil, success: false)
    } catch {
      exportStatusMessage = nil
      exportErrorMessage = error.localizedDescription
      captureExportAnalytics(package: nil, success: false)
    }

    isExportingBackup = false
  }

  func selectBackupForImport() {
    guard !isImportingBackup else { return }
    guard let url = openURLProvider() else {
      importStatusMessage = nil
      importErrorMessage = nil
      return
    }

    isImportingBackup = true
    importStatusMessage = nil
    importErrorMessage = nil

    do {
      let (package, preview) = try service.loadImportPreview(from: url)
      pendingImportPackage = package
      pendingImportPreview = preview
      importStatusMessage =
        "This backup restores dates and text only. Videos and screenshots are not included."
      captureImportPreviewAnalytics(preview: preview, success: true)
    } catch {
      pendingImportPackage = nil
      pendingImportPreview = nil
      importStatusMessage = nil
      importErrorMessage =
        "This is not a valid Dayflow text backup. Import failed. Your existing Dayflow data was not changed."
      captureImportPreviewAnalytics(preview: nil, success: false)
    }

    isImportingBackup = false
  }

  func cancelImportPreview() {
    pendingImportPackage = nil
    pendingImportPreview = nil
  }

  func confirmImportPreview() {
    guard !isImportingBackup, let package = pendingImportPackage else { return }

    isImportingBackup = true
    importErrorMessage = nil

    do {
      let result = try service.importBackup(package)
      pendingImportPackage = nil
      pendingImportPreview = nil

      if result.skippedConflicts > 0 {
        importStatusMessage =
          "Imported \(result.addedTotal) text records from \(result.importedDateRange.startDay) to \(result.importedDateRange.endDay). Some local records already exist and were preserved."
      } else {
        importStatusMessage =
          "Imported \(result.addedTotal) text records from \(result.importedDateRange.startDay) to \(result.importedDateRange.endDay)."
      }
      captureImportResultAnalytics(result: result, success: true)
    } catch {
      importErrorMessage = "Import failed. Your existing Dayflow data was not changed."
      captureImportResultAnalytics(result: nil, success: false)
    }

    isImportingBackup = false
  }

  private func defaultExportFileName(for range: BackupDateRange) -> String {
    "Dayflow text backup \(range.startDay) to \(range.endDay).\(DayflowTextBackupConstants.fileExtension)"
  }

  private func captureExportAnalytics(package: TextBackupPackage?, success: Bool) {
    var properties: [String: Any] = [
      "success": success,
      "scope": exportScope.rawValue,
      "format": DayflowTextBackupConstants.fileExtension,
    ]
    if let package {
      properties["start_day"] = package.dateRange.startDay
      properties["end_day"] = package.dateRange.endDay
      properties["day_count"] = package.dateRange.dayCount
      properties["timeline_card_count"] = package.counts.timelineCardCount
      properties["journal_entry_count"] = package.counts.journalEntryCount
      properties["daily_standup_count"] = package.counts.dailyStandupCount
      properties["total_text_record_count"] = package.counts.totalTextRecordCount
      properties["media_included"] = false
    }
    AnalyticsService.shared.capture("text_backup_exported", properties)
  }

  private func captureImportPreviewAnalytics(preview: ImportPreview?, success: Bool) {
    var properties: [String: Any] = ["success": success]
    if let preview {
      properties["start_day"] = preview.dateRange.startDay
      properties["end_day"] = preview.dateRange.endDay
      properties["day_count"] = preview.dateRange.dayCount
      properties["records_to_add"] = preview.recordsToAdd
      properties["duplicates_to_skip"] = preview.exactDuplicatesToSkip
      properties["conflicts_to_skip"] = preview.conflictsToSkip
      properties["total_text_record_count"] = preview.counts.totalTextRecordCount
      properties["media_included"] = false
    }
    AnalyticsService.shared.capture("text_backup_import_previewed", properties)
  }

  private func captureImportResultAnalytics(result: ImportResult?, success: Bool) {
    var properties: [String: Any] = ["success": success]
    if let result {
      properties["start_day"] = result.importedDateRange.startDay
      properties["end_day"] = result.importedDateRange.endDay
      properties["added_total"] = result.addedTotal
      properties["duplicates_skipped"] = result.skippedDuplicates
      properties["conflicts_skipped"] = result.skippedConflicts
      properties["rejected_items"] = result.rejectedItems
      properties["media_included"] = false
    }
    AnalyticsService.shared.capture("text_backup_imported", properties)
  }

  private static func presentSavePanel(defaultFileName: String) -> URL? {
    let savePanel = NSSavePanel()
    savePanel.title = "Export text backup"
    savePanel.prompt = "Export"
    savePanel.nameFieldStringValue = defaultFileName
    savePanel.allowedContentTypes = [
      UTType(exportedAs: DayflowTextBackupConstants.uniformTypeIdentifier)
    ]
    savePanel.canCreateDirectories = true
    return savePanel.runModal() == .OK ? savePanel.url : nil
  }

  private static func presentOpenPanel() -> URL? {
    let openPanel = NSOpenPanel()
    openPanel.title = "Import Dayflow text backup"
    openPanel.prompt = "Import"
    openPanel.allowedContentTypes = [
      UTType(exportedAs: DayflowTextBackupConstants.uniformTypeIdentifier)
    ]
    openPanel.allowsMultipleSelection = false
    openPanel.canChooseDirectories = false
    openPanel.canChooseFiles = true
    return openPanel.runModal() == .OK ? openPanel.url : nil
  }
}
