import Rational

extension Story {

    enum Spans {
        static let lead = Story.fraction(9, 20)
        static let gap = Story.fraction(3, 10)
        static let tail = Story.fraction(23, 20)
        static let tolerance = Story.fraction(1, 5)
        static let joined = Story.fraction(1, 4)
        static let pace = Story.fraction(9, 25)
        static let pause = Story.fraction(7, 10)
    }
}
