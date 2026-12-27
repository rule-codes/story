public import Rational
public import Transcript

extension Story {

    public struct Voice<Key: Hashable & Sendable>: Sendable, Hashable {
        public var lines: [Key: [Range<Rational>?]]

        public init(_ lines: [Key: [Range<Rational>?]]) {
            self.lines = lines
        }
    }
}

extension Story.Voice {
    public init(_ script: [(key: Key, lines: [[Swift.String]])], heard transcript: Transcript) {
        var text = ""
        for (paragraph, entry) in script.enumerated() {
            if paragraph > 0 { text += "\n\n" }
            for (line, words) in entry.lines.enumerated() {
                if line > 0 { text += "\n" }
                for (index, word) in words.enumerated() {
                    if index > 0 { text += " " }
                    text += word
                }
            }
        }
        let alignment = Transcript.Alignment(Transcript.Script(text), to: transcript)
        var spans: [Int: [Int: Range<Rational>]] = [:]
        for word in alignment.words {
            guard let heard = word.heard else { continue }
            let paragraph = Int(bitPattern: word.script.paragraph)
            let line = Int(bitPattern: word.script.line)
            let span = heard.span
            spans[paragraph, default: [:]][line] =
                spans[paragraph]?[line].map { Story.Spans.from(Swift.min($0.lowerBound, span.lowerBound), to: Swift.max($0.upperBound, span.upperBound)) } ?? span
        }
        var entries: [(paragraph: Int, line: Int, span: Range<Rational>)] = []
        entries.reserveCapacity(alignment.words.count)
        for (paragraph, held) in spans {
            for (line, span) in held { entries.append((paragraph, line, span)) }
        }
        entries.sort { $0.span.lowerBound < $1.span.lowerBound }
        var rest = entries[...]
        let ordered = transcript.words.sorted { $0.span.lowerBound < $1.span.lowerBound }
        var words = ordered[...]
        while let first = rest.first {
            let start = first.span.lowerBound
            let together = rest.prefix { $0.span.lowerBound == start }
            rest = rest.dropFirst(together.count)
            let next = rest.first?.span.lowerBound
            var reach = start
            while let word = words.first, next.map({ word.span.lowerBound < $0 }) ?? true {
                if word.span.lowerBound >= start { reach = Swift.max(reach, word.span.upperBound) }
                words = words.dropFirst()
            }
            let until = next.map { Swift.min(reach, $0) } ?? reach
            for (paragraph, line, span) in together {
                spans[paragraph]?[line] = Story.Spans.from(span.lowerBound, to: Swift.max(span.upperBound, until))
            }
        }
        var lines: [Key: [Range<Rational>?]] = [:]
        var paragraph = 0
        for entry in script where !entry.lines.allSatisfy(\.isEmpty) {
            lines[entry.key] = entry.lines.indices.map { spans[paragraph]?[$0] }
            paragraph += 1
        }
        self.init(lines)
    }

    public static var pace: Rational { Story.Spans.pace }
    public static var pause: Rational { Story.Spans.pause }

    public init(estimating script: [(key: Key, lines: [[Swift.String]])]) {
        var at: Rational = .zero
        var lines: [Key: [Range<Rational>?]] = [:]
        for entry in script {
            lines[entry.key] = entry.lines.map { line in
                let span = Story.Spans.from(at, to: at + Self.pace * Rational(Swift.max(1, line.count)))
                at = span.upperBound + Self.pause
                return span
            }
            at += Self.pause
        }
        self.init(lines)
    }
}
