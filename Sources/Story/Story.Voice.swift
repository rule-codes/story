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
    public static var silent: Self { Self([:]) }

    public init(_ script: [(key: Key, lines: [[Swift.String]])], heard transcript: Transcript) {
        let text = script.map { $0.lines.map { $0.joined(separator: " ") }.joined(separator: "\n") }.joined(separator: "\n\n")
        let alignment = Transcript.Alignment(Transcript.Script(text), to: transcript)
        var spans: [Int: [Int: Range<Rational>]] = [:]
        for word in alignment.words {
            guard let heard = word.heard else { continue }
            let paragraph = Int(bitPattern: word.script.paragraph)
            let line = Int(bitPattern: word.script.line)
            let span = heard.span
            let held = spans[paragraph]?[line]
            spans[paragraph, default: [:]][line] =
                held.map { Swift.min($0.lowerBound, span.lowerBound)..<Swift.max($0.upperBound, span.upperBound) } ?? span
        }
        let starts = spans.values.flatMap { $0.values.map(\.lowerBound) }.sorted()
        for (paragraph, held) in spans {
            for (line, span) in held {
                let next = starts.first { $0 > span.lowerBound }
                let ends = transcript.words.map(\.span).filter { word in
                    word.lowerBound >= span.lowerBound && next.map { word.lowerBound < $0 } ?? true
                }
                let heard = Swift.max(span.upperBound, ends.map(\.upperBound).max() ?? span.upperBound)
                let end = next.map { Swift.max(span.upperBound, Swift.min(heard, $0)) } ?? heard
                spans[paragraph, default: [:]][line] = span.lowerBound..<end
            }
        }
        var lines: [Key: [Range<Rational>?]] = [:]
        let spoken = script.filter { !$0.lines.allSatisfy(\.isEmpty) }
        for (paragraph, entry) in spoken.enumerated() {
            lines[entry.key] = entry.lines.indices.map { spans[paragraph]?[$0] }
        }
        self.init(lines)
    }

    public static var pace: Rational { Story.fraction(9, 25) }
    public static var pause: Rational { Story.fraction(7, 10) }

    public init(estimating script: [(key: Key, lines: [[Swift.String]])]) {
        var at: Rational = .zero
        var lines: [Key: [Range<Rational>?]] = [:]
        for entry in script {
            lines[entry.key] = entry.lines.map { line in
                let span = at..<(at + Self.pace * Rational(Swift.max(1, line.count)))
                at = span.upperBound + Self.pause
                return span
            }
            at += Self.pause
        }
        self.init(lines)
    }
}
