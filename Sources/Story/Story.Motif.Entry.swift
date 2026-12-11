public import Rational

extension Story.Motif {

    public enum Entry: Sendable, Hashable {
        case restarts(from: Rational)
        case anchored(Rational, on: Swift.String)
    }
}
