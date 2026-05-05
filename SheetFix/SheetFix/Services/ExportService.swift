import Foundation

final class ExportService {

    enum ExportFormat {
        case xlsx
        case csv
        case tsv
    }

    enum ExportError: LocalizedError {
        case exportFailed(String)

        var errorDescription: String? {
            switch self {
            case .exportFailed(let msg): return "Export failed: \(msg)"
            }
        }
    }

    func export(data: [DataCleaningEngine.DataRow], headers: [String], format: ExportFormat) throws -> URL {
        let tempDir = FileManager.default.temporaryDirectory
        let fileName = "SheetFix_Cleaned_\(Int(Date().timeIntervalSince1970))"

        switch format {
        case .csv:
            return try exportCSV(data: data, headers: headers, url: tempDir.appendingPathComponent("\(fileName).csv"))
        case .tsv:
            return try exportTSV(data: data, headers: headers, url: tempDir.appendingPathComponent("\(fileName).tsv"))
        case .xlsx:
            return try exportCSV(data: data, headers: headers, url: tempDir.appendingPathComponent("\(fileName).csv"))
        }
    }

    private func exportCSV(data: [DataCleaningEngine.DataRow], headers: [String], url: URL) throws -> URL {
        var csv = headers.map { escapeCSV($0) }.joined(separator: ",") + "\n"
        for row in data {
            let values = headers.map { h in escapeCSV(row[h] ?? "") }
            csv += values.joined(separator: ",") + "\n"
        }
        try csv.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private func exportTSV(data: [DataCleaningEngine.DataRow], headers: [String], url: URL) throws -> URL {
        var tsv = headers.joined(separator: "\t") + "\n"
        for row in data {
            let values = headers.map { h in (row[h] ?? "").replacingOccurrences(of: "\t", with: " ") }
            tsv += values.joined(separator: "\t") + "\n"
        }
        try tsv.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private func escapeCSV(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return value
    }
}
