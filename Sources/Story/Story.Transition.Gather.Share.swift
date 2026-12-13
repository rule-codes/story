extension Story.Transition.Gather {

    public struct Share: Sendable, Hashable {
        public var across: Double
        public var down: Double

        public init(_ across: Double, _ down: Double) {
            self.across = across
            self.down = down
        }
    }
}
