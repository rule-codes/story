public import Ordinal
public import Rational
public import Transcript

extension Story {

    /// A read as it was recorded, laid on a film that follows it: the first paragraph after `lead` seconds, and
    /// `air[p]` seconds of silence added after paragraph `p`, so the film keeps the reader's own pace and adds
    /// silence only between paragraphs and after the last. Its `marks` name moments of it by the film's words.
    /// Every instant is exact, as the recording's words give them.
    public struct Read: Sendable, Hashable {
        public var paragraphs: [[Transcript.Word]]
        public var lead: Rational
        public var air: [Rational]
        public var marks: [Swift.String: Story.Anchor]

        public init(_ paragraphs: [[Transcript.Word]], lead: Rational = .zero, air: [Rational] = [], marks: [Swift.String: Story.Anchor] = [:]) {
            self.paragraphs = paragraphs
            self.lead = lead
            self.air = air
            self.marks = marks
        }

        /// The read with the marks of `words`, whose keys in order are its paragraphs.
        public init(_ paragraphs: [[Transcript.Word]], lead: Rational = .zero, air: [Rational] = [], words: Story.Words) throws(Story.Read.Error) {
            self.init(paragraphs, lead: lead, air: air, marks: try words.marks())
        }
    }
}

extension Story.Read {

    /// How far `paragraph` is moved from the recording onto the film.
    public func shift(of paragraph: Ordinal) -> Rational {
        air.prefix(Int(bitPattern: paragraph)).reduce(lead) { $0 + $1 }
    }

    /// Where `paragraph` starts in the recording.
    public func start(of paragraph: Ordinal) -> Rational {
        paragraphs[Int(bitPattern: paragraph)].first?.span.lowerBound ?? .zero
    }

    /// Where `paragraph` ends in the recording.
    public func end(of paragraph: Ordinal) -> Rational {
        paragraphs[Int(bitPattern: paragraph)].last?.span.upperBound ?? start(of: paragraph)
    }

    /// The film's length: the last paragraph's end and the air after it.
    public var length: Rational {
        guard let last = paragraphs.indices.last else { return lead }
        let paragraph = Ordinal(UInt(last))
        return end(of: paragraph) + shift(of: paragraph) + (air.indices.contains(last) ? air[last] : .zero)
    }

    /// The instant of the film `anchor` names, or `nil` when the read has no such paragraph or word.
    public func instant(_ anchor: Story.Anchor) -> Rational? {
        if let mark = anchor.mark {
            guard var marked = marks[mark], marked.mark == nil else { return nil }
            marked.delay += anchor.delay
            return instant(marked)
        }
        guard let paragraph = anchor.paragraph else { return anchor.delay }
        let index = Int(bitPattern: paragraph)
        guard paragraphs.indices.contains(index) else { return nil }
        guard let word = anchor.word else {
            return (anchor.before ? start(of: paragraph) : end(of: paragraph)) + shift(of: paragraph) + anchor.delay
        }
        let plain = Story.Anchor.plain(word)
        let matches = paragraphs[index].filter { Story.Anchor.plain($0.text) == plain }
        let occurrence = Int(bitPattern: anchor.occurrence)
        guard matches.indices.contains(occurrence) else { return nil }
        let span = matches[occurrence].span
        return (anchor.before ? span.lowerBound : span.upperBound) + shift(of: paragraph) + anchor.delay
    }

    /// Where the recording is cut before `paragraph`: halfway through the silence before it.
    public func cut(before paragraph: Ordinal) -> Rational {
        paragraph == 0 ? .zero : (end(of: paragraph.predecessor.saturating()) + start(of: paragraph)) * .half
    }

    /// Each paragraph's piece of the recording, from the cut before it to the cut after it (the last to the
    /// recording's end, nil), and the instant of the film the piece is laid at.
    public var laid: [(from: Rational, until: Rational?, at: Rational)] {
        paragraphs.indices.map { index in
            let p = Ordinal(UInt(index))
            let until = index + 1 < paragraphs.count ? cut(before: Ordinal(UInt(index + 1))) : nil
            return (cut(before: p), until, cut(before: p) + shift(of: p))
        }
    }
}
