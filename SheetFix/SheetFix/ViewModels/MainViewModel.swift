import Foundation
import SwiftData
import Observation

@MainActor
@Observable
final class MainViewModel {
    var importedFile: SpreadsheetFile?
    var headers: [String] = []
    var rawData: [[String]] = []
    var cleanedData: [DataCleaningEngine.DataRow] = []
    var columns: [ColumnInfo] = []
    var qualityReport: DataQualityAnalyzer.QualityReport?
    var cleaningResult: DataCleaningEngine.CleaningResult?
    var cleaningOptions = CleaningOptions()
    var dataIssues: [DataIssue] = []

    var isImporting = false
    var isAnalyzing = false
    var isCleaning = false
    var isExporting = false
    var errorMessage: String?
    var showError = false

    var currentStep: AppStep = .home

    enum AppStep {
        case home
        case qualityReport
        case cleaning
        case export
    }

    private let parserService = FileParserService()
    private let cleaningEngine = DataCleaningEngine()
    private let qualityAnalyzer = DataQualityAnalyzer()
    private let exportService = ExportService()

    var isProUser: Bool {
        PurchaseManager.shared.isProUnlocked
    }

    var freeCleaningsUsed: Int {
        let defaults = UserDefaults.standard
        let currentMonth = Calendar.current.component(.month, from: Date())
        let currentYear = Calendar.current.component(.year, from: Date())
        let key = "freeCleanings_\(currentYear)_\(currentMonth)"
        return defaults.integer(forKey: key)
    }

    var freeCleaningsRemaining: Int {
        return max(0, 3 - freeCleaningsUsed)
    }

    var canClean: Bool {
        isProUser || freeCleaningsRemaining > 0
    }

    func importFile(url: URL) async {
        isImporting = true
        errorMessage = nil

        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing { url.stopAccessingSecurityScopedResource() }
        }

        do {
            let result = try await parserService.parse(url: url)

            let file = SpreadsheetFile(
                fileName: url.lastPathComponent,
                fileType: url.pathExtension.lowercased()
            )
            file.rowCount = result.totalRows
            file.columnCount = result.headers.count
            file.fileSize = getFileSize(url: url)

            self.importedFile = file
            self.headers = result.headers
            self.rawData = result.rows
            self.columns = result.columns

            self.cleanedData = result.rows.map { row in
                var dict: DataCleaningEngine.DataRow = [:]
                for (i, header) in result.headers.enumerated() where i < row.count {
                    dict[header] = row[i]
                }
                return dict
            }

            isImporting = false
            await analyzeData()
        } catch {
            isImporting = false
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func analyzeData() async {
        isAnalyzing = true
        let report = qualityAnalyzer.analyze(headers: headers, rows: rawData, columns: columns)
        self.qualityReport = report
        self.dataIssues = report.issues
        self.importedFile?.qualityScore = report.score
        isAnalyzing = false
        currentStep = .qualityReport
    }

    func cleanData() async {
        guard canClean else {
            errorMessage = "You've used all free cleanings this month. Upgrade to Pro for unlimited access."
            showError = true
            return
        }

        isCleaning = true

        let (cleaned, result, issues) = cleaningEngine.clean(
            data: cleanedData,
            columns: columns,
            options: cleaningOptions
        )

        self.cleanedData = cleaned
        self.cleaningResult = result
        self.dataIssues = issues
        self.importedFile?.issuesFixed = result.issuesFixed.values.reduce(0, +)
        self.importedFile?.cleaningStatus = "cleaned"

        if !isProUser {
            incrementFreeCleanings()
        }

        isCleaning = false
        currentStep = .export
    }

    func exportData(format: ExportService.ExportFormat) async -> URL? {
        isExporting = true
        defer { isExporting = false }

        do {
            let url = try exportService.export(data: cleanedData, headers: headers, format: format)
            return url
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            return nil
        }
    }

    func reset() {
        importedFile = nil
        headers = []
        rawData = []
        cleanedData = []
        columns = []
        qualityReport = nil
        cleaningResult = nil
        dataIssues = []
        cleaningOptions = CleaningOptions()
        currentStep = .home
    }

    private func getFileSize(url: URL) -> Int64 {
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            return (attributes[.size] as? Int64) ?? 0
        } catch {
            return 0
        }
    }

    private func incrementFreeCleanings() {
        let defaults = UserDefaults.standard
        let currentMonth = Calendar.current.component(.month, from: Date())
        let currentYear = Calendar.current.component(.year, from: Date())
        let key = "freeCleanings_\(currentYear)_\(currentMonth)"
        let current = defaults.integer(forKey: key)
        defaults.set(current + 1, forKey: key)
    }
}
