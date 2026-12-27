import Rational

extension Story {

    package enum Spans {}
}

extension Story.Spans {
    package static func from(_ start: Rational, to end: Rational) -> Range<Rational> { start..<Swift.max(start, end) }
}

extension Story.Spans {
    static let lead: Rational = 0.45
    static let gap: Rational = 0.3
    static let tail: Rational = 1.15
    static let tolerance: Rational = 0.2
    static let joined: Rational = 0.25
    static let pace: Rational = 0.36
    static let before: Rational = 0.08
    static let after: Rational = 0.25
    static let least: Rational = 0.1
    static let pause: Rational = 0.7
    package static let fade: Rational = 1.5
    package static let handover: (out: Rational, in: Rational) = (0.6, 0.7)
    package static let crossfade: Rational = 0.4
    package static let reserve: (delay: Rational, span: Rational) = (0.25, 0.6)
}
