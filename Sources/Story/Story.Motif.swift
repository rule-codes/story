public import Rational
public import Signal

extension Story {

    public struct Motif: Sendable, Hashable {
        public var entry: Entry
        public var duration: Rational
        public var gain: Signal<Float>.Gain

        public init(_ entry: Entry, duration: Rational, gain: Signal<Float>.Gain = .unity) {
            self.entry = entry
            self.duration = duration
            self.gain = gain
        }
    }
}
