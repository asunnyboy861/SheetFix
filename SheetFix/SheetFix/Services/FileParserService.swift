import Foundation

actor FileParserService {

    struct ParsedSpreadsheet {
        let headers: [String]
        let rows: [[String]]
        let columns: [ColumnInfo]
        let totalRows: Int
    }

    enum ParseError: LocalizedError {
        case fileNotFound
        case unsupportedFormat
        case parsingFailed(String)
        case fileTooLarge(maxRows: Int)

        var errorDescription: String? {
            switch self {
            case .fileNotFound: return "File not found."
            case .unsupportedFormat: return "Unsupported file format. Please use XLSX, CSV, or TSV."
            case .parsingFailed(let msg): return "Failed to parse file: \(msg)"
            case .fileTooLarge(let max): return "File exceeds maximum of \(max) rows."
            }
        }
    }

    private let maxRows = 50000

    func parse(url: URL) async throws -> ParsedSpreadsheet {
        let ext = url.pathExtension.lowercased()
        switch ext {
        case "xlsx":
            return try parseXLSX(url: url)
        case "csv":
            return try parseCSV(url: url, delimiter: ",")
        case "tsv":
            return try parseCSV(url: url, delimiter: "\t")
        default:
            throw ParseError.unsupportedFormat
        }
    }

    private func parseCSV(url: URL, delimiter: Character) throws -> ParsedSpreadsheet {
        let content = try String(contentsOf: url, encoding: .utf8)
        let (headers, rows) = parseCSVContent(content, delimiter: delimiter)

        if rows.count > maxRows {
            throw ParseError.fileTooLarge(maxRows: maxRows)
        }

        let columns = detectColumnTypes(headers: headers, rows: rows)

        return ParsedSpreadsheet(
            headers: headers,
            rows: rows,
            columns: columns,
            totalRows: rows.count
        )
    }

    private func parseCSVContent(_ content: String, delimiter: Character) -> (headers: [String], rows: [[String]]) {
        var allRows: [[String]] = []
        var currentField = ""
        var currentRow: [String] = []
        var inQuotes = false
        var i = content.startIndex

        while i < content.endIndex {
            let char = content[i]

            if inQuotes {
                if char == "\"" {
                    let nextIndex = content.index(after: i)
                    if nextIndex < content.endIndex && content[nextIndex] == "\"" {
                        currentField += "\""
                        i = content.index(after: nextIndex)
                    } else {
                        inQuotes = false
                        i = nextIndex
                    }
                } else {
                    currentField += String(char)
                    i = content.index(after: i)
                }
            } else {
                if char == "\"" {
                    inQuotes = true
                    i = content.index(after: i)
                } else if char == delimiter {
                    currentRow.append(currentField)
                    currentField = ""
                    i = content.index(after: i)
                } else if char == "\r" {
                    currentRow.append(currentField)
                    currentField = ""
                    if !currentRow.isEmpty {
                        allRows.append(currentRow)
                    }
                    currentRow = []
                    let nextIndex = content.index(after: i)
                    if nextIndex < content.endIndex && content[nextIndex] == "\n" {
                        i = content.index(after: nextIndex)
                    } else {
                        i = nextIndex
                    }
                } else if char == "\n" {
                    currentRow.append(currentField)
                    currentField = ""
                    if !currentRow.isEmpty {
                        allRows.append(currentRow)
                    }
                    currentRow = []
                    i = content.index(after: i)
                } else {
                    currentField += String(char)
                    i = content.index(after: i)
                }
            }
        }

        if !currentField.isEmpty || !currentRow.isEmpty {
            currentRow.append(currentField)
            if !currentRow.isEmpty {
                allRows.append(currentRow)
            }
        }

        guard !allRows.isEmpty else { return (headers: [], rows: []) }

        let headers = allRows[0].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let dataRows = Array(allRows.dropFirst())

        let normalizedRows = dataRows.map { row in
            var normalized = row.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            while normalized.count < headers.count {
                normalized.append("")
            }
            return Array(normalized.prefix(headers.count))
        }

        return (headers: headers, rows: normalizedRows)
    }

    private func parseXLSX(url: URL) throws -> ParsedSpreadsheet {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw ParseError.fileNotFound
        }

        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        try unzipXLSX(at: url, to: tempDir)

        let sharedStringsPath = tempDir.appendingPathComponent("xl/sharedStrings.xml")
        let sheetPath = tempDir.appendingPathComponent("xl/worksheets/sheet1.xml")

        var sharedStrings: [String] = []
        if FileManager.default.fileExists(atPath: sharedStringsPath.path) {
            let data = try Data(contentsOf: sharedStringsPath)
            sharedStrings = parseSharedStrings(data: data)
        }

        guard FileManager.default.fileExists(atPath: sheetPath.path) else {
            throw ParseError.parsingFailed("Cannot find worksheet data")
        }

        let sheetData = try Data(contentsOf: sheetPath)
        let (headers, rows) = parseSheet(data: sheetData, sharedStrings: sharedStrings)

        if rows.count > maxRows {
            throw ParseError.fileTooLarge(maxRows: maxRows)
        }

        let columns = detectColumnTypes(headers: headers, rows: rows)

        return ParsedSpreadsheet(
            headers: headers,
            rows: rows,
            columns: columns,
            totalRows: rows.count
        )
    }

    private func unzipXLSX(at source: URL, to destination: URL) throws {
        try ZipExtractor.extract(zipFile: source, to: destination)
    }

    private func parseSharedStrings(data: Data) -> [String] {
        var strings: [String] = []
        let parser = SharedStringsXMLParser { string in
            strings.append(string)
        }
        let xmlParser = XMLParser(data: data)
        xmlParser.delegate = parser
        xmlParser.parse()
        return strings
    }

    private func parseSheet(data: Data, sharedStrings: [String]) -> (headers: [String], rows: [[String]]) {
        let parser = SheetXMLParser(sharedStrings: sharedStrings)
        let xmlParser = XMLParser(data: data)
        xmlParser.delegate = parser
        xmlParser.parse()

        let allRows = parser.rows
        guard !allRows.isEmpty else { return (headers: [], rows: []) }

        let headers = allRows[0]
        let dataRows = Array(allRows.dropFirst())

        return (headers: headers, rows: dataRows)
    }

    private func detectColumnTypes(headers: [String], rows: [[String]]) -> [ColumnInfo] {
        var columns: [ColumnInfo] = []

        for (index, header) in headers.enumerated() {
            var col = ColumnInfo(originalName: header)
            let values = rows.compactMap { $0.count > index ? $0[index] : nil }.filter { !$0.isEmpty }

            if values.isEmpty {
                col.detectedType = .unknown
                col.nullCount = rows.count
                columns.append(col)
                continue
            }

            col.nullCount = rows.count - values.count
            col.uniqueValueCount = Set(values).count

            let sampleSize = min(50, values.count)
            let sample = Array(values.prefix(sampleSize))

            var dateCount = 0
            var intCount = 0
            var decimalCount = 0
            var emailCount = 0
            var phoneCount = 0
            var boolCount = 0

            for value in sample {
                if isDate(value) { dateCount += 1 }
                if isInteger(value) { intCount += 1 }
                if isDecimal(value) { decimalCount += 1 }
                if isEmail(value) { emailCount += 1 }
                if isPhone(value) { phoneCount += 1 }
                if isBoolean(value) { boolCount += 1 }
            }

            let threshold = Int(Double(sampleSize) * 0.6)

            if emailCount >= threshold { col.detectedType = .email }
            else if phoneCount >= threshold { col.detectedType = .phone }
            else if dateCount >= threshold { col.detectedType = .date }
            else if boolCount >= threshold { col.detectedType = .boolean }
            else if decimalCount >= threshold { col.detectedType = .decimal }
            else if intCount >= threshold { col.detectedType = .integer }
            else { col.detectedType = .text }

            let totalValues = values.count
            let uniqueValues = Set(values).count
            col.duplicateCount = totalValues - uniqueValues

            columns.append(col)
        }

        return columns
    }

    private func isDate(_ s: String) -> Bool {
        let trimmed = s.trimmingCharacters(in: .whitespaces)
        let formats = [
            "MM/dd/yyyy", "dd/MM/yyyy", "yyyy-MM-dd", "MM-dd-yyyy",
            "dd-MM-yyyy", "MMM dd, yyyy", "dd MMM yyyy", "MM/dd/yy",
            "yyyy/MM/dd", "M/d/yyyy", "d/M/yyyy"
        ]
        for fmt in formats {
            let formatter = DateFormatter()
            formatter.dateFormat = fmt
            formatter.locale = Locale(identifier: "en_US_POSIX")
            if formatter.date(from: trimmed) != nil { return true }
        }
        return false
    }

    private func isInteger(_ s: String) -> Bool {
        return Int(s.trimmingCharacters(in: .whitespaces)) != nil
    }

    private func isDecimal(_ s: String) -> Bool {
        let cleaned = s.trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "€", with: "")
            .replacingOccurrences(of: "£", with: "")
            .replacingOccurrences(of: ",", with: "")
        return Double(cleaned) != nil && cleaned.contains(".")
    }

    private func isEmail(_ s: String) -> Bool {
        return s.contains("@") && s.contains(".") && !s.contains(" ")
    }

    private func isPhone(_ s: String) -> Bool {
        let digits = s.filter { $0.isNumber }
        return digits.count >= 7 && digits.count <= 15
    }

    private func isBoolean(_ s: String) -> Bool {
        let lower = s.lowercased().trimmingCharacters(in: .whitespaces)
        return ["true", "false", "yes", "no", "1", "0", "y", "n"].contains(lower)
    }
}

final class SharedStringsXMLParser: NSObject, XMLParserDelegate {
    private let onString: (String) -> Void
    private var currentText = ""
    private var isInT = false

    init(onString: @escaping (String) -> Void) {
        self.onString = onString
        super.init()
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        if elementName == "t" {
            isInT = true
            currentText = ""
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if isInT {
            currentText += string
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "t" {
            isInT = false
            onString(currentText)
        }
    }
}

final class SheetXMLParser: NSObject, XMLParserDelegate {
    private let sharedStrings: [String]
    var rows: [[String]] = []

    private var currentRow: [String] = []
    private var currentText = ""
    private var isInV = false
    private var currentCellType: String?

    init(sharedStrings: [String]) {
        self.sharedStrings = sharedStrings
        super.init()
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        if elementName == "row" {
            currentRow = []
        } else if elementName == "c" {
            currentCellType = attributeDict["t"]
            currentText = ""
        } else if elementName == "v" {
            isInV = true
            currentText = ""
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if isInV {
            currentText += string
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "v" {
            isInV = false
            let value: String
            if currentCellType == "s" {
                if let index = Int(currentText), index < sharedStrings.count {
                    value = sharedStrings[index]
                } else {
                    value = currentText
                }
            } else {
                value = currentText
            }
            currentRow.append(value)
        } else if elementName == "row" {
            if !currentRow.isEmpty {
                rows.append(currentRow)
            }
        }
    }
}
