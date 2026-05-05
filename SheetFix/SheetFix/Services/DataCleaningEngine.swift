import Foundation

final class DataCleaningEngine {

    typealias DataRow = [String: String]

    struct CleaningResult {
        let originalRows: Int
        let cleanedRows: Int
        let issuesFixed: [String: Int]
        let removedDuplicates: Int
        let normalizedColumns: Int
    }

    func clean(data: [DataRow], columns: [ColumnInfo], options: CleaningOptions) -> (cleanedData: [DataRow], result: CleaningResult, issues: [DataIssue]) {
        var workingData = data
        var allIssues: [DataIssue] = []
        var issuesFixed: [String: Int] = [:]
        var removedDuplicates = 0
        var normalizedColumns = 0

        if options.trimSpaces {
            let (trimmed, count) = trimSpaces(data: workingData)
            workingData = trimmed
            issuesFixed["trimSpaces"] = count
        }

        if options.removeNonPrintable {
            let (cleaned, count) = removeNonPrintableChars(data: workingData)
            workingData = cleaned
            issuesFixed["nonPrintable"] = count
        }

        if options.normalizeColumnNames {
            let (renamed, count, _) = normalizeColumnNames(data: workingData, columns: columns)
            workingData = renamed
            normalizedColumns = count
            issuesFixed["columnNames"] = count
        }

        if options.standardizeDates {
            let (standardized, count, dateIssues) = standardizeDateFormats(data: workingData, columns: columns)
            workingData = standardized
            issuesFixed["dates"] = count
            allIssues.append(contentsOf: dateIssues)
        }

        if options.standardizeCurrency {
            let (standardized, count) = standardizeCurrencyFormats(data: workingData, columns: columns)
            workingData = standardized
            issuesFixed["currency"] = count
        }

        if options.removeDuplicates {
            let (deduped, count, dupIssues) = removeDuplicates(data: workingData, columns: columns)
            workingData = deduped
            removedDuplicates = count
            issuesFixed["duplicates"] = count
            allIssues.append(contentsOf: dupIssues)
        }

        if options.handleMissingValues {
            let (filled, count) = handleMissingValues(data: workingData, columns: columns, strategy: options.missingValueStrategy)
            workingData = filled
            issuesFixed["missingValues"] = count
        }

        let result = CleaningResult(
            originalRows: data.count,
            cleanedRows: workingData.count,
            issuesFixed: issuesFixed,
            removedDuplicates: removedDuplicates,
            normalizedColumns: normalizedColumns
        )

        return (workingData, result, allIssues)
    }

    private func trimSpaces(data: [DataRow]) -> (trimmed: [DataRow], count: Int) {
        var count = 0
        let trimmed = data.map { row in
            var newRow: DataRow = [:]
            for (key, value) in row {
                let trimmedValue = value.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmedValue != value { count += 1 }
                newRow[key] = trimmedValue
            }
            return newRow
        }
        return (trimmed, count)
    }

    private func removeNonPrintableChars(data: [DataRow]) -> (cleaned: [DataRow], count: Int) {
        var count = 0
        let printable = CharacterSet.whitespacesAndNewlines
            .union(.alphanumerics)
            .union(.punctuationCharacters)
            .union(.symbols)

        let cleaned = data.map { row in
            var newRow: DataRow = [:]
            for (key, value) in row {
                let filtered = value.unicodeScalars.filter { printable.contains($0) || $0 == "\t" }
                let newValue = String(String.UnicodeScalarView(filtered))
                if newValue != value { count += 1 }
                newRow[key] = newValue
            }
            return newRow
        }
        return (cleaned, count)
    }

    private func normalizeColumnNames(data: [DataRow], columns: [ColumnInfo]) -> (renamed: [DataRow], count: Int, mapping: [String: String]) {
        let commonAliases: [String: String] = [
            "product id": "Product ID", "productid": "Product ID", "prod_id": "Product ID",
            "sku": "SKU", "item code": "SKU", "itemcode": "SKU", "product code": "SKU",
            "product name": "Product Name", "productname": "Product Name", "item name": "Product Name",
            "price": "Price", "unit price": "Price", "unitprice": "Price", "cost": "Price",
            "qty": "Quantity", "quantity": "Quantity", "amount": "Quantity",
            "date": "Date", "order date": "Date", "orderdate": "Date", "invoice date": "Date",
            "email": "Email", "e-mail": "Email", "email address": "Email",
            "phone": "Phone", "telephone": "Phone", "tel": "Phone",
            "total": "Total", "total amount": "Total", "grand total": "Total",
            "first name": "First Name", "firstname": "First Name", "fname": "First Name",
            "last name": "Last Name", "lastname": "Last Name", "lname": "Last Name",
            "company": "Company", "company name": "Company", "vendor": "Company", "supplier": "Company",
        ]

        var mapping: [String: String] = [:]
        var count = 0

        for column in columns {
            let lowerName = column.originalName
                .lowercased()
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "_", with: " ")
                .replacingOccurrences(of: "-", with: " ")

            if let normalized = commonAliases[lowerName] {
                if normalized != column.originalName {
                    mapping[column.originalName] = normalized
                    count += 1
                }
            } else {
                let titleCased = column.originalName
                    .lowercased()
                    .replacingOccurrences(of: "_", with: " ")
                    .split(separator: " ")
                    .map { $0.prefix(1).uppercased() + $0.dropFirst() }
                    .joined(separator: " ")
                if titleCased != column.originalName {
                    mapping[column.originalName] = titleCased
                    count += 1
                }
            }
        }

        let renamed = data.map { row in
            var newRow: DataRow = [:]
            for (key, value) in row {
                let newKey = mapping[key] ?? key
                newRow[newKey] = value
            }
            return newRow
        }

        return (renamed, count, mapping)
    }

    private func standardizeDateFormats(data: [DataRow], columns: [ColumnInfo]) -> (standardized: [DataRow], count: Int, issues: [DataIssue]) {
        let dateFormats = [
            "MM/dd/yyyy", "dd/MM/yyyy", "yyyy-MM-dd", "MM-dd-yyyy",
            "dd-MM-yyyy", "MMM dd, yyyy", "dd MMM yyyy", "MM/dd/yy",
            "dd/MM/yy", "yyyy/MM/dd", "M/d/yyyy", "d/M/yyyy"
        ]

        var count = 0
        var issues: [DataIssue] = []
        let targetFormat = "yyyy-MM-dd"
        let dateColumns = columns.filter { $0.detectedType == .date }

        let standardized = data.map { row in
            var newRow = row
            for col in dateColumns {
                let colName = col.normalizedName
                guard let value = row[colName], !value.isEmpty else { continue }

                var parsedDate: Date?
                for fmt in dateFormats {
                    let formatter = DateFormatter()
                    formatter.dateFormat = fmt
                    formatter.locale = Locale(identifier: "en_US_POSIX")
                    parsedDate = formatter.date(from: value.trimmingCharacters(in: .whitespaces))
                    if parsedDate != nil { break }
                }

                if let date = parsedDate {
                    let outputFormatter = DateFormatter()
                    outputFormatter.dateFormat = targetFormat
                    let newValue = outputFormatter.string(from: date)
                    if newValue != value {
                        count += 1
                        newRow[colName] = newValue
                    }
                } else {
                    issues.append(DataIssue(
                        issueType: .dateFormat,
                        severity: .warning,
                        column: colName,
                        description: "Cannot parse date: \"\(value)\"",
                        suggestedFix: "Manual review needed"
                    ))
                }
            }
            return newRow
        }

        return (standardized, count, issues)
    }

    private func standardizeCurrencyFormats(data: [DataRow], columns: [ColumnInfo]) -> (standardized: [DataRow], count: Int) {
        var count = 0
        let currencyColumns = columns.filter { $0.detectedType == .currency || $0.detectedType == .decimal }

        let standardized = data.map { row in
            var newRow = row
            for col in currencyColumns {
                let colName = col.normalizedName
                guard let value = row[colName], !value.isEmpty else { continue }

                let cleaned = value
                    .replacingOccurrences(of: "$", with: "")
                    .replacingOccurrences(of: "€", with: "")
                    .replacingOccurrences(of: "£", with: "")
                    .replacingOccurrences(of: "¥", with: "")
                    .replacingOccurrences(of: "USD", with: "")
                    .replacingOccurrences(of: "EUR", with: "")
                    .replacingOccurrences(of: "GBP", with: "")
                    .replacingOccurrences(of: ",", with: "")
                    .trimmingCharacters(in: .whitespaces)

                if let num = Double(cleaned) {
                    let formatted = String(format: "%.2f", num)
                    if formatted != value {
                        count += 1
                        newRow[colName] = formatted
                    }
                }
            }
            return newRow
        }

        return (standardized, count)
    }

    private func removeDuplicates(data: [DataRow], columns: [ColumnInfo]) -> (deduped: [DataRow], count: Int, issues: [DataIssue]) {
        var seen: Set<String> = []
        var deduped: [DataRow] = []
        var count = 0
        var issues: [DataIssue] = []

        for (index, row) in data.enumerated() {
            let key = row.values.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }.joined(separator: "|")
            if seen.contains(key) {
                count += 1
                issues.append(DataIssue(
                    issueType: .duplicate,
                    severity: .critical,
                    column: "All",
                    row: index,
                    description: "Duplicate row found",
                    suggestedFix: "Removed duplicate"
                ))
            } else {
                seen.insert(key)
                deduped.append(row)
            }
        }

        return (deduped, count, issues)
    }

    private func handleMissingValues(data: [DataRow], columns: [ColumnInfo], strategy: CleaningOptions.MissingValueStrategy) -> (filled: [DataRow], count: Int) {
        var count = 0

        switch strategy {
        case .leaveEmpty:
            return (data, 0)
        case .removeRow:
            let filled = data.filter { row in
                let hasEmpty = row.values.contains { $0.trimmingCharacters(in: .whitespaces).isEmpty }
                if hasEmpty { count += 1 }
                return !hasEmpty
            }
            return (filled, count)
        case .fillDefault:
            let filled = data.map { row in
                var newRow = row
                for (key, value) in row {
                    if value.trimmingCharacters(in: .whitespaces).isEmpty {
                        newRow[key] = "N/A"
                        count += 1
                    }
                }
                return newRow
            }
            return (filled, count)
        }
    }
}
