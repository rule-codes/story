public import Rational

extension Story {

    /// One line of a beat's words as the picture answers it: the turn that happens on it and the framing the
    /// camera takes for it, either of which may be left as it is. In a film that follows its read as recorded, a
    /// line is an instant of the read instead, `at` an anchor, and its framing may take `span` seconds to reach.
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
