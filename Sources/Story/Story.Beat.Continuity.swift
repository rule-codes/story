extension Story.Beat {

    /// Whether a beat starts a fresh visual passage or continues the preceding beat's stage clock.
    public enum Continuity: Sendable, Hashable {
        case standalone
        case continues
    }
}
