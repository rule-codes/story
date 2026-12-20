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
        var distinct: [Rational] = []
        for start in starts where distinct.last != start { distinct.append(start) }
        var successor: [Rational: Rational] = [:]
        for index in distinct.indices.dropLast() { successor[distinct[index]] = distinct[index + 1] }
        var reach: [Rational: Rational] = [:]
        var current = -1
        for word in transcript.words.map(\.span).sorted(by: { $0.lowerBound < $1.lowerBound }) {
            while current + 1 < distinct.count, distinct[current + 1] <= word.lowerBound { current += 1 }
            guard current >= 0 else { continue }
            let key = distinct[current]
            reach[key] = Swift.max(reach[key] ?? word.upperBound, word.upperBound)
        }
        for (paragraph, held) in spans {
            for (line, span) in held {
                let next = successor[span.lowerBound]
                let heard = Swift.max(span.upperBound, reach[span.lowerBound] ?? span.upperBound)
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

    public static var pace: Rational { Story.Spans.pace }
    public static var pause: Rational { Story.Spans.pause }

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
