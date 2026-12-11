public import Rational

extension Story {

    public enum Timing: Sendable, Hashable {
        case tempo
        case read(lead: Rational, air: [Rational])
    }
}
