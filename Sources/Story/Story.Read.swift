public import Ordinal
public import Rational
public import Transcript

extension Story {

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

        public init(_ paragraphs: [[Transcript.Word]], lead: Rational = .zero, air: [Rational] = [], words: Story.Words) throws(Story.Read.Error) {
            self.init(paragraphs, lead: lead, air: air, marks: try words.marks())
        }
    }
}

extension Story.Read {

    public func shift(of paragraph: Ordinal) -> Rational {
        air.prefix(Int(bitPattern: paragraph)).reduce(lead) { $0 + $1 }
    }

    public func start(of paragraph: Ordinal) -> Rational {
        paragraphs[Int(bitPattern: paragraph)].first?.span.lowerBound ?? .zero
    }

    public func end(of paragraph: Ordinal) -> Rational {
        paragraphs[Int(bitPattern: paragraph)].last?.span.upperBound ?? start(of: paragraph)
    }

    public var length: Rational {
        guard let last = paragraphs.indices.last else { return lead }
        let paragraph = Ordinal(UInt(last))
        return end(of: paragraph) + shift(of: paragraph) + (air.indices.contains(last) ? air[last] : .zero)
    }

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

    public func cut(before paragraph: Ordinal) -> Rational {
        paragraph == 0 ? .zero : (end(of: paragraph.predecessor.saturating()) + start(of: paragraph)) * .half
    }

    public var laid: [(from: Rational, until: Rational?, at: Rational)] {
        paragraphs.indices.map { index in
            let p = Ordinal(UInt(index))
            let until = index + 1 < paragraphs.count ? cut(before: Ordinal(UInt(index + 1))) : nil
            return (cut(before: p), until, cut(before: p) + shift(of: p))
        }
    }
}
