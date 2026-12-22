public import Rational

extension Story.Scene {

    public struct Line: Sendable {
        public var turn: Story.Turn?
        public var framing: Story.Framing?
        public var at: Story.Anchor?
        public var span: Rational?

        public init(turn: Story.Turn?, framing: Story.Framing?, at: Story.Anchor? = nil, span: Rational? = nil) {
            self.turn = turn
            self.framing = framing
            self.at = at
            self.span = span
        }
    }
}

extension Story.Scene.Line: Swift.Equatable {}
extension Story.Scene.Line: Swift.Hashable {}
