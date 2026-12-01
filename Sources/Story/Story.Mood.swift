public import Signal

extension Story {

    /// Relative musical intensity carried by a beat.
    public enum Mood: Sendable, Hashable {
        case bright
        case warm
        case quiet
        case dark
    }
}

extension Story.Mood {

    /// Linear gain multiplier for this mood.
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
