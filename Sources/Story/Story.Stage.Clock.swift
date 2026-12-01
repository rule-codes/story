public import Rational

extension Story.Stage {

    /// Whether a stage is rendered as a timeless still or at a live clock instant.
    public enum Clock: Sendable, Hashable {
        case still
        case at(Rational)
    }
}

extension Story.Stage.Clock {

    public var instant: Rational? {
        switch self {
        case .still:
            nil

        case .at(let instant):
            instant
        }
    }

    /// The live clock time in seconds, or `nil` for a still.
    public var seconds: Double? {
        instant.map(Story.seconds)
    }

    /// Whether the stage is animating in time rather than rendered as a still.
    public var isLive: Bool {
        instant != nil
    }
}
