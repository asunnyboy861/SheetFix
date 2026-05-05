import Foundation

struct CleaningOptions {
    var trimSpaces: Bool = true
    var removeNonPrintable: Bool = true
    var normalizeColumnNames: Bool = true
    var standardizeDates: Bool = true
    var standardizeCurrency: Bool = true
    var removeDuplicates: Bool = true
    var handleMissingValues: Bool = false
    var missingValueStrategy: MissingValueStrategy = .leaveEmpty

    enum MissingValueStrategy: String, CaseIterable {
        case leaveEmpty = "leaveEmpty"
        case removeRow = "removeRow"
        case fillDefault = "fillDefault"
    }

    static var proOnlyOptions: Set<String> = [
        "removeDuplicates",
        "standardizeDates",
        "normalizeColumnNames",
        "standardizeCurrency"
    ]
}
