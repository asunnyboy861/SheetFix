import Foundation
import SwiftData

@Model
final class SpreadsheetFile {
    var id: UUID
    var fileName: String
    var fileType: String
    var importDate: Date
    var rowCount: Int
    var columnCount: Int
    var fileSize: Int64
    var cleaningStatus: String
    var qualityScore: Int
    var issuesFixed: Int

    init(fileName: String, fileType: String) {
        self.id = UUID()
        self.fileName = fileName
        self.fileType = fileType
        self.importDate = Date()
        self.rowCount = 0
        self.columnCount = 0
        self.fileSize = 0
        self.cleaningStatus = "imported"
        self.qualityScore = 0
        self.issuesFixed = 0
    }
}
