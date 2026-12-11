public import Rational

extension Story {

    public struct Event: Sendable {
        public var what: any Hashable & Sendable
        public var at: Rational
        public var lasting: Rational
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

    public func names(_ what: some Hashable & Sendable) -> Bool {
        AnyHashable(self.what) == AnyHashable(what)
    }
}
