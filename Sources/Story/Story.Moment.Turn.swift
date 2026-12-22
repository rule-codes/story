public import Rational

extension Story.Moment {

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

    public init<T: Hashable & Sendable>(_ value: T, at: Rational) {
        self.init(Story.Turn(value), at: at)
    }
}

extension Story.Moment.Turn: Swift.Equatable {}
extension Story.Moment.Turn: Swift.Hashable {}
