import Foundation

struct DataIssue: Identifiable, Hashable {
    let id: UUID
    let issueType: IssueType
    let severity: Severity
    let column: String
    let row: Int?
    let description: String
    let suggestedFix: String
    var isFixed: Bool

    enum IssueType: String, CaseIterable, Codable {
        case duplicate = "duplicate"
        case dateFormat = "dateFormat"
        case extraSpaces = "extraSpaces"
        case mergedCell = "mergedCell"
        case inconsistentColumnName = "inconsistentColumnName"
        case mixedCurrency = "mixedCurrency"
        case missingValue = "missingValue"
        case invalidEmail = "invalidEmail"
        case invalidPhone = "invalidPhone"
        case nonPrintableChars = "nonPrintableChars"
    }

    enum Severity: String, CaseIterable, Codable {
        case critical = "critical"
        case warning = "warning"
        case info = "info"
    }

    init(issueType: IssueType, severity: Severity, column: String, row: Int? = nil, description: String, suggestedFix: String = "") {
        self.id = UUID()
        self.issueType = issueType
        self.severity = severity
        self.column = column
        self.row = row
        self.description = description
        self.suggestedFix = suggestedFix
        self.isFixed = false
    }
}
