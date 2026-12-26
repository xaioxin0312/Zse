import Foundation

protocol DiagnosticLogging {
    func append(category: String, message: String, at date: Date) throws
    func recent(limit: Int) -> [DiagnosticEvent]
    func clear() throws
}

/// JSON-lines-like JSON array in Application Support; fields are redacted before disk write.
final class FileDiagnosticLogStore: DiagnosticLogging {
    private let fileURL: URL
    private let maxEntries: Int
    private let queue = DispatchQueue(label: "MergedGarage.Diagnostics", qos: .utility)
    private var cached: [DiagnosticEvent]?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(fileManager: FileManager = .default, maxEntries: Int = 1000, fileURL: URL? = nil) {
        self.maxEntries = max(50, maxEntries)
        self.fileURL = fileURL ?? fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MergedGarage", isDirectory: true).appendingPathComponent("diagnostics-v1.json")
        try? fileManager.createDirectory(at: self.fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    }

    func append(category: String, message: String, at date: Date = .now) throws {
        try queue.sync {
            var values = loadUnlocked()
            values.append(DiagnosticEvent(timestamp: date, category: Self.redact(category),
                                          redactedMessage: Self.redact(message)))
            if values.count > maxEntries { values.removeFirst(values.count - maxEntries) }
            try encoder.encode(values).write(to: fileURL, options: .atomic)
            try? markExcludedFromBackup()
            cached = values
        }
    }

    func recent(limit: Int = 100) -> [DiagnosticEvent] {
        queue.sync { Array(loadUnlocked().suffix(max(0, limit))) }
    }

    func clear() throws {
        try queue.sync {
            let empty = try encoder.encode([DiagnosticEvent]())
            try empty.write(to: fileURL, options: .atomic)
            try? markExcludedFromBackup()
            cached = []
        }
    }

    private func markExcludedFromBackup() throws {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = fileURL
        try url.setResourceValues(values)
    }

    private func loadUnlocked() -> [DiagnosticEvent] {
        if let cached { return cached }
        guard let data = try? Data(contentsOf: fileURL), let values = try? decoder.decode([DiagnosticEvent].self, from: data) else {
            cached = []; return []
        }
        cached = values
        return values
    }

    private static func redact(_ value: String) -> String {
        // 【待真机实测回填】Extend this allowlist/redaction after logs are reviewed.
        let patterns = [
            #"(?i)(authorization|cookie|token|password|secret|vin|plate|latitude|longitude)\s*[:=]\s*[^\s,;]+"#,
            #"(?i)bearer\s+[A-Za-z0-9._~+/-]+=*"#,
            #"\b[A-Fa-f0-9]{32,}\b"#
        ]
        return patterns.reduce(value) { text, pattern in
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            return regex.stringByReplacingMatches(in: text, range: range, withTemplate: "[REDACTED]")
        }
    }
}
