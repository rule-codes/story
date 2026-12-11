public import Dependency
public import Picture

extension Story.Transition.Gather {

    public struct Points: Sendable, Hashable {
        public var coming: Share?
        public var leaving: Share?
        public var standing: Bool

        public init(coming: Share? = nil, leaving: Share? = nil, standing: Bool = false) {
            self.coming = coming
            self.leaving = leaving
            self.standing = standing
        }
    }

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

    public enum Key {}
}

extension Story.Transition.Gather.Points.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: Story.Transition.Gather.Points { .init() }
}

extension Story.Transition.Gather {

    public enum Lettering {}
}

extension Story.Transition.Gather.Lettering: Dependency::Dependency<Never>.Key {
    public static var liveValue: [Picture.Element] { [] }
}
