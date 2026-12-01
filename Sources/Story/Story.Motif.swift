public import Rational
public import Signal

extension Story {

    /// A musical theme's entry rule, total duration, and base gain.
    public struct Motif: Sendable, Hashable {
        public var entry: Entry
        /// How long the theme's recording lasts, in exact seconds.
        public var duration: Rational
        public var gain: Signal<Float>.Gain

        /// A theme whose recording lasts `duration` seconds.
        public init(_ entry: Entry, duration: Rational, gain: Signal<Float>.Gain = .unity) {
            self.entry = entry
            self.duration = duration
            self.gain = gain
        }
    }
}
