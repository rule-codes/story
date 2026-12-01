public import Rational

extension Story.Moment {

    /// A turn of some place and the instant it happens.
    public struct Turn: Sendable {
        public var turn: Story.Turn
        public var at: Rational

        public init(_ turn: Story.Turn, at: Rational) {
            self.turn = turn
            self.at = at
        }
    }
}

extension Story.Moment.Turn {

    /// `value`, a turn of some place, at `at`.
    public init<T: Hashable & Sendable>(_ value: T, at: Rational) {
        self.init(Story.Turn(value), at: at)
    }
}
