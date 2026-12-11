public import Rational

extension Story.Framing {

    public struct Cue: Sendable, Hashable {
        public var at: Rational
        public var framing: Story.Framing
        public var span: Rational?

        public init(at: Rational, framing: Story.Framing, span: Rational? = nil) {
            self.at = at
            self.framing = framing
            self.span = span
        }
    }
}
