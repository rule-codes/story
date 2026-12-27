public import Ordinal
public import Rational
import Standard_Library_Extensions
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

    static func start(_ paragraph: [Transcript.Word]) -> Rational { paragraph.first?.span.lowerBound ?? .zero }

    static func end(_ paragraph: [Transcript.Word]) -> Rational { paragraph.last?.span.upperBound ?? .zero }

    static func cut(_ earlier: [Transcript.Word], _ later: [Transcript.Word]) -> Rational { (end(earlier) + start(later)) * .half }

    func words(of paragraph: Ordinal) -> [Transcript.Word]? {
        Int(exactly: paragraph).flatMap { paragraphs.element(at: $0) }
    }

    public func shift(of paragraph: Ordinal) -> Rational {
        air.prefix(Swift.max(0, Int(exactly: paragraph) ?? air.count)).reduce(lead) { $0 + $1 }
    }

    public func start(of paragraph: Ordinal) -> Rational? {
        words(of: paragraph).map(Self.start)
    }

    public func end(of paragraph: Ordinal) -> Rational? {
        words(of: paragraph).map(Self.end)
    }

    public var length: Rational {
        Self.end(paragraphs.last ?? []) + air.prefix(paragraphs.count).reduce(lead) { $0 + $1 }
    }

    public func instant(_ anchor: Story.Anchor) -> Rational? {
        if let mark = anchor.mark {
            guard var marked = marks[mark], marked.mark == nil else { return nil }
            marked.delay += anchor.delay
            return instant(marked)
        }
        guard let paragraph = anchor.paragraph else { return anchor.delay }
        guard let words = words(of: paragraph) else { return nil }
        guard let word = anchor.word else {
            return (anchor.before ? Self.start(words) : Self.end(words)) + shift(of: paragraph) + anchor.delay
        }
        let plain = Story.Anchor.plain(word)
        let matches = words.filter { Story.Anchor.plain($0.text) == plain }
        guard let span = Int(exactly: anchor.occurrence).flatMap({ matches.element(at: $0) })?.span else { return nil }
        return (anchor.before ? span.lowerBound : span.upperBound) + shift(of: paragraph) + anchor.delay
    }

    public func cut(before paragraph: Ordinal) -> Rational? {
        guard let words = words(of: paragraph) else { return nil }
        guard let earlier = Int(exactly: paragraph).flatMap({ paragraphs.prefix(Swift.max(0, $0)).last }) else { return .zero }
        return Self.cut(earlier, words)
    }

    public var laid: [(from: Rational, until: Rational?, at: Rational)] {
        var laid: [(from: Rational, until: Rational?, at: Rational)] = []
        laid.reserveCapacity(paragraphs.count)
        var from: Rational = .zero
        var shift = lead
        var following = paragraphs[...]
        var air = air[...]
        for paragraph in paragraphs {
            following = following.dropFirst()
            let until = following.first.map { Self.cut(paragraph, $0) }
            laid.append((from, until, from + shift))
            from = until ?? from
            shift += air.popFirst() ?? .zero
        }
        return laid
    }
}
