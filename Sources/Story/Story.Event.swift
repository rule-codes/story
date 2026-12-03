public import Rational

extension Story {

    /// Something that happens in a place's picture at an instant: a thing lands, a line is drawn, a row comes.
    /// A place names what happens there by a value of its own, held here without its type, and says when: so a
    /// sound set on the event stays on its picture when the film's timing moves.
    public struct Event: Sendable {
        /// What happens, as its place names it.
        public var what: any Hashable & Sendable
        /// When it happens: from the start of its place's passage as the place gives it, and of the film as a
        /// schedule gives it.
        public var at: Rational
        /// How long it goes on; no time for what happens at once.
        public var lasting: Rational
        /// Where across the picture it happens, from -1 at the left edge to 1 at the right.
        public var across: Double

        public init(_ what: some Hashable & Sendable, at: Rational, lasting: Rational = .zero, across: Double = 0) {
            self.what = what
            self.at = at
            self.lasting = lasting
            self.across = across
        }
    }
}

extension Story.Event {

    /// Whether this is what a place names `what`.
    public func names(_ what: some Hashable & Sendable) -> Bool {
        AnyHashable(self.what) == AnyHashable(what)
    }
}
