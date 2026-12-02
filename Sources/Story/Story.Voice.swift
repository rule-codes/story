public import Rational
public import Transcript

extension Story {

    /// Where each line of each passage, by `Key`, was heard in the narration take, in seconds of the take, exact;
    /// nil for a line that was not heard.
    public struct Voice<Key: Hashable & Sendable>: Sendable, Hashable {
        public var lines: [Key: [Range<Rational>?]]

        public init(_ lines: [Key: [Range<Rational>?]]) {
            self.lines = lines
        }
    }
}

extension Story.Voice {
    public static var silent: Self { Self([:]) }

    /// Aligns `script` against a recognized `transcript` to locate each line's spoken span: from its first matched
    /// word to the end of the last heard word before the next line's first matched word, so a word heard but not
    /// matched belongs to the line it follows; the last line runs to the end of the last heard word.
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

    /// How long a word takes, and the pause after a line, where the voice is estimated.
    public static var pace: Rational { Story.fraction(9, 25) }
    public static var pause: Rational { Story.fraction(7, 10) }

    /// Estimates spoken line spans from word counts when no recorded take is present.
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
