public import Rational

extension Story.Stage {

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

    public var seconds: Double? {
        instant.map(Story.seconds)
    }

    public var isLive: Bool {
        instant != nil
    }
}
