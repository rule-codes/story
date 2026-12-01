import Easing
import Numeric
public import Rational

extension Story {

    /// Where a walker is and where in its stride: `stride` swings between -1 and 1 while it walks and is 0 at rest.
    public struct Walk: Sendable, Hashable {
        public var position: Double
        public var stride: Double

        public init(position: Double, stride: Double) {
            self.position = position
            self.stride = stride
        }
    }
}

extension Story.Walk {

    /// Whether the walker is under way.
    public var isWalking: Bool { stride != 0 }
}

extension Story.Stage {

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
        guard let instant = clock.instant, going > 0, going < 1 else {
            return Story.Walk(position: position, stride: 0)
        }
        return Story.Walk(position: position, stride: Double.sin(2 * Double.pi * Double(instant - start) / Double(pace)))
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
