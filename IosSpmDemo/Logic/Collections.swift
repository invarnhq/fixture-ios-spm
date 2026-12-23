import Foundation

enum CSVError: Error, Equatable {
    case unterminatedQuote(line: Int)
    case unexpectedQuote(line: Int)
}

/// A small RFC 4180 style reader: commas, quoted fields, doubled quotes,
/// line breaks inside quotes, and LF or CRLF line ends.
enum CSVParser {
    static func parse(_ text: String) throws -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var fieldWasQuoted = false
        var line = 1
        var iterator = Array(text).makeIterator()
        var pending: Character? = iterator.next()

        func endField() {
            row.append(field)
            field = ""
            fieldWasQuoted = false
        }
        func endRow() {
            endField()
            rows.append(row)
            row = []
        }

        while let character = pending {
            pending = iterator.next()
            if inQuotes {
                if character == "\"" {
                    if pending == "\"" {
                        field.append("\"")
                        pending = iterator.next()
                    } else {
                        inQuotes = false
                    }
                } else {
                    if character == "\n" || character == "\r\n" { line += 1 }
                    field.append(character)
                }
                continue
            }
            switch character {
            case "\"":
                guard field.isEmpty, !fieldWasQuoted else { throw CSVError.unexpectedQuote(line: line) }
                inQuotes = true
                fieldWasQuoted = true
            case ",":
                endField()
            case "\n", "\r\n":
                endRow()
                line += 1
            case "\r":
                endRow()
                line += 1
            default:
                if fieldWasQuoted { throw CSVError.unexpectedQuote(line: line) }
                field.append(character)
            }
        }
        if inQuotes { throw CSVError.unterminatedQuote(line: line) }
        if !field.isEmpty || !row.isEmpty || fieldWasQuoted { endRow() }
        return rows
    }

    static func encode(_ rows: [[String]]) -> String {
        rows.map { row in
            row.map { field in
                let needsQuotes = field.contains(",") || field.contains("\"") || field.contains("\n") || field.contains("\r")
                guard needsQuotes else { return field }
                return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
            }.joined(separator: ",")
        }.joined(separator: "\n")
    }
}

/// Least-recently-used cache with a fixed capacity.
struct LRUCache<Key: Hashable, Value> {
    let capacity: Int
    private var storage: [Key: Value] = [:]
    /// Most recently used first.
    private(set) var order: [Key] = []
    private(set) var evictions = 0

    init(capacity: Int) {
        precondition(capacity > 0, "capacity must be positive")
        self.capacity = capacity
    }

    var count: Int { storage.count }
    var isEmpty: Bool { storage.isEmpty }

    mutating func value(for key: Key) -> Value? {
        guard let value = storage[key] else { return nil }
        touch(key)
        return value
    }

    func peek(_ key: Key) -> Value? { storage[key] }

    mutating func set(_ value: Value, for key: Key) {
        if storage[key] != nil {
            storage[key] = value
            touch(key)
            return
        }
        if storage.count == capacity, let oldest = order.popLast() {
            storage[oldest] = nil
            evictions += 1
        }
        storage[key] = value
        order.insert(key, at: 0)
    }

    @discardableResult
    mutating func removeValue(for key: Key) -> Value? {
        guard let value = storage.removeValue(forKey: key) else { return nil }
        order.removeAll { $0 == key }
        return value
    }

    mutating func removeAll() {
        storage.removeAll()
        order.removeAll()
    }

    private mutating func touch(_ key: Key) {
        if let index = order.firstIndex(of: key) { order.remove(at: index) }
        order.insert(key, at: 0)
    }
}

enum PageMarker: Equatable {
    case page(Int)
    case gap
}

/// Page maths for a paged list. Pages are numbered from 1.
enum Paginator {
    static func pageCount(total: Int, perPage: Int) -> Int {
        guard total > 0, perPage > 0 else { return 0 }
        return (total + perPage - 1) / perPage
    }

    static func range(page: Int, total: Int, perPage: Int) -> Range<Int>? {
        let pages = pageCount(total: total, perPage: perPage)
        guard (1...max(pages, 1)).contains(page), pages > 0 else { return nil }
        let start = (page - 1) * perPage
        return start..<min(start + perPage, total)
    }

    /// First, last, the current page and `radius` pages either side; gaps
    /// stand in for skipped runs of two or more pages.
    static func markers(current: Int, pages: Int, radius: Int = 1) -> [PageMarker] {
        guard pages > 0 else { return [] }
        let current = min(max(current, 1), pages)
        var shown = Set([1, pages])
        for page in (current - radius)...(current + radius) where (1...pages).contains(page) {
            shown.insert(page)
        }
        var out: [PageMarker] = []
        var previous = 0
        for page in shown.sorted() {
            if page - previous == 2 {
                out.append(.page(previous + 1))
            } else if page - previous > 2 {
                out.append(.gap)
            }
            out.append(.page(page))
            previous = page
        }
        return out
    }
}
