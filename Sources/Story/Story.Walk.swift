import Easing
import Numeric
public import Rational

extension Story {

    /// Where a walker is and where in its stride: `stride` swings between -1 and 1 while it walks, less wide over
    /// its first and last steps, and is 0 at rest. `travelled` and `remaining` are how far it has come and has
    /// still to go, so that whoever draws it can set its feet down by the ground covered.
    public struct Walk: Sendable, Hashable {
        public var position: Double
        public var stride: Double
        public var travelled: Double
        public var remaining: Double

        public init(position: Double, stride: Double, travelled: Double = 0, remaining: Double = 0) {
            self.position = position
            self.stride = stride
            self.travelled = travelled
            self.remaining = remaining
        }
    }
}

extension Story.Walk {

    /// Whether the walker is under way.
    public var isWalking: Bool { stride != 0 }
}

extension Story.Stage {

    /// The share of a walk at each end over which the stride widens from rest and narrows to it.
    public static let settling = 0.12

    /// A walk from `a` to `b` that starts at `start` and takes `span`, a stride every `pace` seconds.
    public func walk(
        from start: Rational,
        over span: Rational,
        between a: Double,
        and b: Double,
        pace: Rational = 0.8
    ) -> Story.Walk {
        let going = eased(Easing<Double>.glide, from: start, over: span)
        let position = a + (b - a) * going
        let travelled = Swift.abs(b - a) * going
        let remaining = Swift.abs(b - a) * (1 - going)
        guard let instant = clock.instant, going > 0, going < 1 else {
            return Story.Walk(position: position, stride: 0, travelled: travelled, remaining: remaining)
        }
        let width = Easing<Double>.smoothstep(from: 0, to: Self.settling, at: Swift.min(going, 1 - going))
        let stride = width * Double.sin(2 * Double.pi * Double(instant - start) / Double(pace))
        return Story.Walk(position: position, stride: stride, travelled: travelled, remaining: remaining)
    }

    /// A slow swing between -1 and 1 at `rate` radians a second; 0 for a still.
    public func sway(rate: Double, phase: Double = 0) -> Double {
        clock.sway(rate: rate, phase: phase)
    }
}

extension Story.Stage.Clock {

    /// A slow swing between -1 and 1 at `rate` radians a second; 0 for a still.
    public func sway(rate: Double, phase: Double = 0) -> Double {
        guard let seconds else { return 0 }
        return Double.sin(rate * seconds + phase)
    }
}
