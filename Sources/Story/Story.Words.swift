public import IETF_RFC_5646
import Ordinal

extension Story {

    public struct Words: Sendable, Hashable {
        public var language: IETF.RFC.`5646`.Tag
        public var order: [Swift.String]
        public var text: [Swift.String: Swift.String]

        public init(_ language: IETF.RFC.`5646`.Tag, _ entries: KeyValuePairs<Swift.String, Swift.String>) {
            var order: [Swift.String] = []
            var text: [Swift.String: Swift.String] = [:]
            for (key, value) in entries {
                if text.updateValue(value, forKey: key) == nil { order.append(key) }
            }
            self.language = language
            self.order = order
            self.text = text
        }
    }
}

extension Story.Words {
    public static let pauses: Set<Swift.String> = ["/", "//"]

    public func lines(_ key: Swift.String) -> [[Swift.String]] {
        var lines: [[Swift.String]] = []
        Self.pieces(
            of: Swift.Substring(text[key] ?? ""),
            separatedBy: { $0 == "|" },
            each: { line in
                var words: [Swift.String] = []
                Self.pieces(
                    of: line,
                    separatedBy: { $0 == " " },
                    each: { piece in
                        guard !Self.pauses.contains(Swift.String(piece)) else { return }
                        let word = Self.token(piece).word
                        if !word.isEmpty { words.append(word) }
                    }
                )
                if !words.isEmpty { lines.append(words) }
            }
        )
        return lines
    }

    public func script(_ keys: [Swift.String]) -> [(key: Swift.String, lines: [[Swift.String]])] {
        var seen = Set<Swift.String>(minimumCapacity: keys.count)
        var script: [(key: Swift.String, lines: [[Swift.String]])] = []
        script.reserveCapacity(keys.count)
        for key in keys where seen.insert(key).inserted { script.append((key, lines(key))) }
        return script
    }

    public func marks() throws(Story.Read.Error) -> [Swift.String: Story.Anchor] {
        var marks: [Swift.String: Story.Anchor] = [:]
        func add(_ name: Swift.String, _ anchor: Story.Anchor) throws(Story.Read.Error) {
            guard marks.updateValue(anchor, forKey: name) == nil else { throw .mark(name) }
        }
        for (index, key) in order.enumerated() {
            guard let written = text[key], written.contains("{") else { continue }
            let paragraph = Ordinal(UInt(index))
            var seen: [Swift.String: Ordinal] = [:]
            var waiting: [Swift.String] = []
            try Self.pieces(
                of: Swift.Substring(written),
                separatedBy: { $0 == " " || $0 == "|" },
                each: { piece throws(Story.Read.Error) in
                    guard !Self.pauses.contains(Swift.String(piece)) else { return }
                    let token = Self.token(piece)
                    waiting += token.before
                    guard !token.word.isEmpty else {
                        waiting += token.after
                        return
                    }
                    let plain = Story.Anchor.plain(token.word)
                    let occurrence = seen[plain] ?? 0
                    seen[plain] = occurrence.successor.saturating()
                    for name in waiting {
                        try add(name, Story.Anchor(paragraph: paragraph, word: token.word, occurrence: occurrence, before: true))
                    }
                    waiting = []
                    let end = Story.Anchor.after(token.word, in: paragraph, occurrence: occurrence)
                    for name in token.after { try add(name, end) }
                }
            )
            for name in waiting {
                try add(name, Story.Anchor.end(paragraph))
            }
        }
        return marks
    }

    static func pieces<Failure: Swift.Error>(
        of text: Swift.Substring,
        separatedBy isSeparator: (Swift.Character) -> Swift.Bool,
        each body: (Swift.Substring) throws(Failure) -> Swift.Void
    ) throws(Failure) {
        var rest = text
        while !rest.isEmpty {
            let end = rest.firstIndex(where: isSeparator) ?? rest.endIndex
            if end != rest.startIndex { try body(rest[..<end]) }
            rest = rest[end...].dropFirst()
        }
    }

    static func token(_ text: Swift.Substring) -> (before: [Swift.String], word: Swift.String, after: [Swift.String]) {
        var before: [Swift.String] = []
        var after: [Swift.String] = []
        var word = ""
        var mark: Swift.String?
        for character in text {
            if character == "{" {
                mark = ""
            } else if character == "}", let name = mark {
                if word.isEmpty { before.append(name) } else { after.append(name) }
                mark = nil
            } else if mark != nil {
                mark?.append(character)
            } else {
                word.append(character)
            }
        }
        return (before, word, after)
    }
}
