public import Rational

extension Story {

    public struct Line<Turn: Hashable & Sendable>: Sendable, Hashable {
        public var turn: Turn?
        public var framing: Story.Framing?
        public var at: Story.Anchor?
        public var span: Rational?

        public init(_ turn: Turn? = nil, _ framing: Story.Framing? = nil, at: Story.Anchor? = nil, over span: Rational? = nil) {
            self.turn = turn
            self.framing = framing
            self.at = at
            self.span = span
        }
    }
}
