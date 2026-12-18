import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct ExportFile: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }
    var text: String
    init(text: String) { self.text = text }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents, let text = String(data:data,encoding:.utf8) else { throw CocoaError(.fileReadCorruptFile) }
        self.text = text
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: Data(text.utf8)) }
}
enum ExportService {
    static func escape(_ value: String) -> String {
        // Defuse spreadsheet formulas in user-entered cells.
        let leading = value.drop(while: { $0.isWhitespace }).first
        let safe = leading.map { "=+-@".contains($0) } == true || value.hasPrefix("\t") || value.hasPrefix("\r") ? "'" + value : value
        return "\"" + safe.replacingOccurrences(of:"\"",with:"\"\"") + "\""
    }
    static func measurements(_ values:[Measurement]) -> String {
        let header = (["date"] + Metric.allCases.map { $0.rawValue + " (" + $0.unit(false) + ")" } + ["notes"]).map(escape).joined(separator:",")
        return ([header] + values.map { m in
            ([ISO8601DateFormatter().string(from:m.date)] + Metric.allCases.map { metric in m[keyPath:metric.key].map { String($0) } ?? "" } + [m.notes]).map(escape).joined(separator:",")
        }).joined(separator:"\r\n")
    }
    static func workouts(_ values:[WorkoutRecord]) -> String {
        (["day,date,status,minutes,painBefore,painAfter,notes,details"] + values.map { w in
            [String(w.day), ISO8601DateFormatter().string(from:w.date), w.status, String(w.minutes),String(w.painBefore),String(w.painAfter),w.notes,w.details].map(escape).joined(separator:",")
        }).joined(separator:"\r\n")
    }
}
