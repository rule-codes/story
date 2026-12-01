public import Rational

extension Story {

    /// How a film is laid in time.
    public enum Timing: Sendable, Hashable {
        /// Each beat on a beat of the film's tempo, the read cut at its pauses to land there.
        case tempo
        /// As the read was recorded: its paragraphs `lead` seconds in, with `air[p]` seconds of silence after
        /// paragraph `p`, every beat and line at an anchor of the read.
        case read(lead: Rational, air: [Rational])
    }
}
