public import Dependency

extension Story.Transition.Gather {

    /// Where on the frame a passage's painting gathers, as shares of the frame's width and height: the point it
    /// spreads from as it comes, and the point it contracts to as it leaves. Two passages that meet at a cut
    /// are given the same point, on something both show, so that one becomes the other there. Where a point
    /// is not given, the painting gathers about its vignette's middle.
    public struct Points: Sendable, Hashable {
        public var coming: Share?
        public var leaving: Share?

        public init(coming: Share? = nil, leaving: Share? = nil) {
            self.coming = coming
            self.leaving = leaving
        }
    }

    /// A point of the frame, as shares of its width and height from its top left.
    public struct Share: Sendable, Hashable {
        public var across: Double
        public var down: Double

        public init(_ across: Double, _ down: Double) {
            self.across = across
            self.down = down
        }
    }
}

extension Story.Transition.Gather.Points {

    /// The key of where the frame's painting gathers.
    public enum Key {}
}

extension Story.Transition.Gather.Points.Key: Dependency::Dependency.Key {
    public static var liveValue: Story.Transition.Gather.Points { .init() }
}
