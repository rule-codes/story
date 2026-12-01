public import Rational

extension Story.Schedule {

    /// A slice of the narration take and the instant of the film it plays at.
    public struct Utterance: Sendable, Hashable {
        public var take: Range<Rational>
        public var at: Rational

        public init(take: Range<Rational>, at: Rational) {
            self.take = take
            self.at = at
        }
    }
}
