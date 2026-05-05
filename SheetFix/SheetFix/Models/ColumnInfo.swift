import Foundation

struct ColumnInfo: Identifiable, Hashable {
    let id: UUID
    var originalName: String
    var normalizedName: String
    var detectedType: DetectedType
    var formatPattern: String?
    var nullCount: Int
    var duplicateCount: Int
    var uniqueValueCount: Int

    enum DetectedType: String, CaseIterable, Codable {
        case text = "text"
        case integer = "integer"
        case decimal = "decimal"
        case date = "date"
        case currency = "currency"
        case email = "email"
        case phone = "phone"
        case url = "url"
        case boolean = "boolean"
        case unknown = "unknown"
    }

    init(originalName: String) {
        self.id = UUID()
        self.originalName = originalName
        self.normalizedName = originalName
        self.detectedType = .unknown
        self.formatPattern = nil
        self.nullCount = 0
        self.duplicateCount = 0
        self.uniqueValueCount = 0
    }
}
