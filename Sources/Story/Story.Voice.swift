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
        var count = 0
        for word in alignment.words {
            guard let heard = word.heard else { continue }
            let paragraph = Int(bitPattern: word.script.paragraph)
            let line = Int(bitPattern: word.script.line)
            let span = heard.span
            let held = spans[paragraph]?[line]
            if held == nil { count += 1 }
            spans[paragraph, default: [:]][line] =
                held.map { Swift.min($0.lowerBound, span.lowerBound)..<Swift.max($0.upperBound, span.upperBound) } ?? span
        }
        var starts: [(start: Rational, reach: Rational?)] = []
        starts.reserveCapacity(count)
        for held in spans.values {
            for span in held.values { starts.append((span.lowerBound, nil)) }
        }
        starts.sort { $0.start < $1.start }
        var distinct = 0
        for index in starts.indices where distinct == 0 || starts[distinct - 1].start != starts[index].start {
            starts[distinct] = starts[index]
            distinct += 1
        }
        starts.removeLast(starts.count - distinct)
        func following(_ time: Rational) -> Int {
            var (low, high) = (0, starts.count)
            while low < high {
                let middle = (low + high) / 2
                if starts[middle].start <= time { low = middle + 1 } else { high = middle }
            }
            return low
        }
        for word in transcript.words {
            let index = following(word.span.lowerBound) - 1
            guard index >= 0 else { continue }
            starts[index].reach = Swift.max(starts[index].reach ?? word.span.upperBound, word.span.upperBound)
        }
        for (paragraph, held) in spans {
            for (line, span) in held {
                let index = following(span.lowerBound)
                let heard = Swift.max(span.upperBound, starts[index - 1].reach ?? span.upperBound)
                let end = index < starts.count ? Swift.max(span.upperBound, Swift.min(heard, starts[index].start)) : heard
                spans[paragraph]?[line] = span.lowerBound..<end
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
                let span = at..<(at + Self.pace * Rational(Swift.max(1, line.count)))
                at = span.upperBound + Self.pause
                return span
            }
            at += Self.pause
        }
        self.init(lines)
    }
}
