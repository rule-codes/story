extension Story.Beat {

    /// Whether a beat fades out at its end or rests on screen without draining away.
    public enum Ending: Sendable, Hashable {
        case fades
        case rests
    }
}
