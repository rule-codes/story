import Ordinal
public import IETF_RFC_5646

extension Story {

    /// Every word a film says in one language, by key in the order they are said. A key's text is split into lines
    /// by `|`; a `/` or `//` between words is a pause; `{name}` is a mark, the end of the word it follows or the
    /// start of the word it precedes, or the end of its paragraph where it stands alone after the last word, so a
    /// script can name a moment of the read in any language.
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

    /// Splits the text for `key` into lines of words, stripping pauses and marks.
    public func lines(_ key: Swift.String) -> [[Swift.String]] {
        (text[key] ?? "")
            .split(separator: "|")
            .map { line in
                line.split(separator: " ")
                    .filter { !Self.pauses.contains(Swift.String($0)) }
                    .map { Self.token($0).word }
                    .filter { !$0.isEmpty }
            }
            .filter { !$0.isEmpty }
    }

    /// Deduplicates `keys` in first-appearance order and pairs each with its parsed lines.
    public func script(_ keys: [Swift.String]) -> [(key: Swift.String, lines: [[Swift.String]])] {
        var seen: Set<Swift.String> = []
        return keys.filter { seen.insert($0).inserted }.map { ($0, lines($0)) }
    }

    /// Every mark, as the anchor of the word it is on: the keys in order are the read's paragraphs.
    public func marks() throws(Story.Read.Error) -> [Swift.String: Story.Anchor] {
        var marks: [Swift.String: Story.Anchor] = [:]
        func add(_ name: Swift.String, _ anchor: Story.Anchor) throws(Story.Read.Error) {
            guard marks.updateValue(anchor, forKey: name) == nil else { throw .mark(name) }
        }
        for (index, key) in order.enumerated() {
            let paragraph = Ordinal(UInt(index))
            var seen: [Swift.String: Ordinal] = [:]
            var waiting: [Swift.String] = []
            let tokens = (text[key] ?? "")
                .split(whereSeparator: { $0 == " " || $0 == "|" })
                .filter { !Self.pauses.contains(Swift.String($0)) }
            for token in tokens.map(Self.token) {
                waiting += token.before
                guard !token.word.isEmpty else {
                    waiting += token.after
                    continue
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
            for name in waiting {
                try add(name, Story.Anchor.end(paragraph))
            }
        }
        return marks
    }

    /// A word of the text with the marks before and after it taken off.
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
