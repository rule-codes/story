public import Signal

extension Story {

    public enum Mood: Sendable, Hashable {
        case bright
        case warm
        case quiet
        case dark
    }
}

extension Story.Mood {

    public var gain: Signal<Float>.Gain {
        switch self {
        case .bright:
            1

        case .warm:
            0.8

        case .quiet:
            0.55

        case .dark:
            0.1
        }
    }
}
