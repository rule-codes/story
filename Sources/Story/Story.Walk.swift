import Easing
import Numeric
public import Rational

extension Story {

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

    public var isWalking: Bool { stride != 0 }
}

extension Story.Stage {

    public static let settling = 0.12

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

    public func sway(rate: Double, phase: Double = 0) -> Double {
        clock.sway(rate: rate, phase: phase)
    }
}

extension Story.Stage.Clock {

    public func sway(rate: Double, phase: Double = 0) -> Double {
        guard let seconds else { return 0 }
        return Double.sin(rate * seconds + phase)
    }
}
