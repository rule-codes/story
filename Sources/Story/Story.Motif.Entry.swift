public import Rational

extension Story.Motif {

    /// How a musical motif enters when a beat begins using its theme, at an exact point of its recording in seconds.
    public enum Entry: Sendable, Hashable {
        case restarts(from: Rational)
        case anchored(Rational, on: Swift.String)
    }
}
