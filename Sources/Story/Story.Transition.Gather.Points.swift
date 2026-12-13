extension Story.Transition.Gather {

    public struct Points: Sendable, Hashable {
        public var coming: Share?
        public var leaving: Share?
        public var arrival: Arrival

        public init(coming: Share? = nil, leaving: Share? = nil, arrival: Arrival = .drained) {
            self.coming = coming
            self.leaving = leaving
            self.arrival = arrival
        }
    }
}
