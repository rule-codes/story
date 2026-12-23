import Rational

extension Story {

    package enum Spans {}
}

extension Story.Spans {
    static let lead = Story.fraction(9, 20)
    static let gap = Story.fraction(3, 10)
    static let tail = Story.fraction(23, 20)
    static let tolerance = Story.fraction(1, 5)
    static let joined = Story.fraction(1, 4)
    static let pace = Story.fraction(9, 25)
    static let pause = Story.fraction(7, 10)
    package static let fade = Story.fraction(3, 2)
    package static let handover = (out: Story.fraction(3, 5), in: Story.fraction(7, 10))
    package static let crossfade = Story.fraction(2, 5)
    package static let reserve = (delay: Story.fraction(1, 4), span: Story.fraction(3, 5))
}
