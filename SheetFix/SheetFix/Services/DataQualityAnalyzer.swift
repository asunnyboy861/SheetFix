import Foundation

final class DataQualityAnalyzer {

    struct QualityReport {
        let score: Int
        let totalRows: Int
        let totalColumns: Int
        let issues: [DataIssue]
        let criticalCount: Int
        let warningCount: Int
        let infoCount: Int
    }

    func analyze(headers: [String], rows: [[String]], columns: [ColumnInfo]) -> QualityReport {
        var allIssues: [DataIssue] = []

        allIssues.append(contentsOf: detectDuplicates(headers: headers, rows: rows))
        allIssues.append(contentsOf: detectDateIssues(headers: headers, rows: rows, columns: columns))
        allIssues.append(contentsOf: detectExtraSpaces(headers: headers, rows: rows))
        allIssues.append(contentsOf: detectNonPrintableChars(headers: headers, rows: rows))
        allIssues.append(contentsOf: detectColumnNameIssues(columns: columns))
        allIssues.append(contentsOf: detectCurrencyIssues(headers: headers, rows: rows, columns: columns))
        allIssues.append(contentsOf: detectMissingValues(headers: headers, rows: rows))

        let criticalCount = allIssues.filter { $0.severity == .critical }.count
        let warningCount = allIssues.filter { $0.severity == .warning }.count
        let infoCount = allIssues.filter { $0.severity == .info }.count

        let score = calculateQualityScore(
            totalRows: rows.count,
            criticalCount: criticalCount,
            warningCount: warningCount,
            infoCount: infoCount
        )

        return QualityReport(
            score: score,
            totalRows: rows.count,
            totalColumns: headers.count,
            issues: allIssues,
            criticalCount: criticalCount,
            warningCount: warningCount,
            infoCount: infoCount
        )
    }

    private func calculateQualityScore(totalRows: Int, criticalCount: Int, warningCount: Int, infoCount: Int) -> Int {
        let _ = criticalCount + warningCount + infoCount
        guard totalRows > 0 else { return 100 }

        let criticalPenalty = Double(criticalCount) * 2.0
        let warningPenalty = Double(warningCount) * 0.5
        let infoPenalty = Double(infoCount) * 0.1

        let totalPenalty = criticalPenalty + warningPenalty + infoPenalty
        let penaltyPerRow = totalPenalty / Double(totalRows)

        let score = max(0, min(100, Int(100 - penaltyPerRow * 10)))
        return score
    }

    private func detectDuplicates(headers: [String], rows: [[String]]) -> [DataIssue] {
        var issues: [DataIssue] = []
        var seen: Set<String> = []

        for (index, row) in rows.enumerated() {
            let key = row.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }.joined(separator: "|")
            if seen.contains(key) {
                issues.append(DataIssue(
                    issueType: .duplicate,
                    severity: .critical,
                    column: "All",
                    row: index,
                    description: "Duplicate row detected",
                    suggestedFix: "Remove duplicate row"
                ))
            } else {
                seen.insert(key)
            }
        }

        return issues
    }

    private func detectDateIssues(headers: [String], rows: [[String]], columns: [ColumnInfo]) -> [DataIssue] {
        var issues: [DataIssue] = []
        let dateColumns = columns.enumerated().filter { $0.element.detectedType == .date }

        for (colIndex, col) in dateColumns {
            var formats: Set<String> = []
            for row in rows where colIndex < row.count && !row[colIndex].isEmpty {
                let value = row[colIndex].trimmingCharacters(in: .whitespaces)
                if let fmt = detectDateFormat(value) {
                    formats.insert(fmt)
                }
            }
            if formats.count > 1 {
                issues.append(DataIssue(
                    issueType: .dateFormat,
                    severity: .critical,
                    column: col.originalName,
                    description: "Multiple date formats found: \(formats.joined(separator: ", "))",
                    suggestedFix: "Standardize to yyyy-MM-dd"
                ))
            }
        }

        return issues
    }

    private func detectExtraSpaces(headers: [String], rows: [[String]]) -> [DataIssue] {
        var count = 0
        for row in rows {
            for value in row {
                let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed != value && !value.isEmpty { count += 1 }
            }
        }

        if count > 0 {
            return [DataIssue(
                issueType: .extraSpaces,
                severity: .warning,
                column: "All",
                description: "\(count) cells with extra spaces found",
                suggestedFix: "Trim all extra spaces"
            )]
        }
        return []
    }

    private func detectNonPrintableChars(headers: [String], rows: [[String]]) -> [DataIssue] {
        let printable = CharacterSet.whitespacesAndNewlines
            .union(.alphanumerics)
            .union(.punctuationCharacters)
            .union(.symbols)

        var count = 0
        for row in rows {
            for value in row {
                let hasNonPrintable = value.unicodeScalars.contains { !printable.contains($0) && $0 != "\t" }
                if hasNonPrintable { count += 1 }
            }
        }

        if count > 0 {
            return [DataIssue(
                issueType: .nonPrintableChars,
                severity: .warning,
                column: "All",
                description: "\(count) cells with non-printable characters found",
                suggestedFix: "Remove non-printable characters"
            )]
        }
        return []
    }

    private func detectColumnNameIssues(columns: [ColumnInfo]) -> [DataIssue] {
        var issues: [DataIssue] = []
        let commonAliases: Set<String> = [
            "product id", "productid", "prod_id", "sku", "item code", "itemcode",
            "product code", "product name", "productname", "item name", "price",
            "unit price", "unitprice", "cost", "qty", "quantity", "amount",
            "date", "order date", "orderdate", "invoice date", "email", "e-mail",
            "email address", "phone", "telephone", "tel", "total", "total amount",
            "grand total", "first name", "firstname", "fname", "last name",
            "lastname", "lname", "company", "company name", "vendor", "supplier"
        ]

        for col in columns {
            let lowerName = col.originalName
                .lowercased()
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "_", with: " ")
                .replacingOccurrences(of: "-", with: " ")

            if commonAliases.contains(lowerName) {
                let titleCased = col.originalName
                    .lowercased()
                    .split(separator: " ")
                    .map { $0.prefix(1).uppercased() + $0.dropFirst() }
                    .joined(separator: " ")

                if titleCased != col.originalName {
                    issues.append(DataIssue(
                        issueType: .inconsistentColumnName,
                        severity: .warning,
                        column: col.originalName,
                        description: "Non-standard column name: \"\(col.originalName)\"",
                        suggestedFix: "Rename to \"\(titleCased)\""
                    ))
                }
            }

            if col.originalName.contains("_") || col.originalName == col.originalName.uppercased() {
                issues.append(DataIssue(
                    issueType: .inconsistentColumnName,
                    severity: .warning,
                    column: col.originalName,
                    description: "Non-standard column name format: \"\(col.originalName)\"",
                    suggestedFix: "Normalize to Title Case"
                ))
            }
        }

        return issues
    }

    private func detectCurrencyIssues(headers: [String], rows: [[String]], columns: [ColumnInfo]) -> [DataIssue] {
        var issues: [DataIssue] = []
        let currencyColumns = columns.enumerated().filter { $0.element.detectedType == .currency || $0.element.detectedType == .decimal }

        for (colIndex, col) in currencyColumns {
            var hasCurrencySymbol = false
            var hasPlainNumber = false

            for row in rows where colIndex < row.count {
                let value = row[colIndex]
                if value.contains("$") || value.contains("€") || value.contains("£") || value.contains("¥") {
                    hasCurrencySymbol = true
                } else if Double(value.replacingOccurrences(of: ",", with: "")) != nil {
                    hasPlainNumber = true
                }
            }

            if hasCurrencySymbol && hasPlainNumber {
                issues.append(DataIssue(
                    issueType: .mixedCurrency,
                    severity: .warning,
                    column: col.originalName,
                    description: "Mixed currency formats in column",
                    suggestedFix: "Standardize to plain decimal format"
                ))
            }
        }

        return issues
    }

    private func detectMissingValues(headers: [String], rows: [[String]]) -> [DataIssue] {
        var issues: [DataIssue] = []
        var missingCounts: [Int] = Array(repeating: 0, count: headers.count)

        for row in rows {
            for (i, value) in row.enumerated() where i < headers.count {
                if value.trimmingCharacters(in: .whitespaces).isEmpty {
                    missingCounts[i] += 1
                }
            }
        }

        for (i, count) in missingCounts.enumerated() where count > 0 {
            issues.append(DataIssue(
                issueType: .missingValue,
                severity: .info,
                column: headers[i],
                description: "\(count) missing values in column \"\(headers[i])\"",
                suggestedFix: "Review and fill missing values"
            ))
        }

        return issues
    }

    private func detectDateFormat(_ s: String) -> String? {
        let formats = [
            "MM/dd/yyyy", "dd/MM/yyyy", "yyyy-MM-dd", "MM-dd-yyyy",
            "dd-MM-yyyy", "MMM dd, yyyy", "dd MMM yyyy", "MM/dd/yy",
            "yyyy/MM/dd", "M/d/yyyy", "d/M/yyyy"
        ]
        for fmt in formats {
            let formatter = DateFormatter()
            formatter.dateFormat = fmt
            formatter.locale = Locale(identifier: "en_US_POSIX")
            if formatter.date(from: s) != nil { return fmt }
        }
        return nil
    }
}
