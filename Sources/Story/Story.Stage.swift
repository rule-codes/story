public import Easing
public import Ordinal
public import Rational
import Standard_Library_Extensions

extension Story {

    public struct Stage: Sendable, Hashable {
        public var clock: Clock
        public var length: Rational?
        public var lines: [Range<Rational>]
        public var starts: [Rational]
        public var entry: Story.Transition.Way
        public var exit: Story.Transition.Way

        public init(
            clock: Clock,
            length: Rational?,
            lines: [Range<Rational>] = [],
            starts: [Rational] = [0],
            entry: Story.Transition.Way = .drains,
            exit: Story.Transition.Way = .drains
        ) {
            self.clock = clock
            self.length = length
            self.lines = lines
            self.starts = starts
            self.entry = entry
            self.exit = exit
        }
    }
}

extension Story.Stage {
    public static let still = Self(clock: .still, length: nil)
    public static let lead: Rational = 0.6
    public static let room = 0.85
    public static let travel = 150.0

    public var isLive: Bool { clock.isLive }

    public var spoken: Rational { lines.last?.upperBound ?? .zero }

    public func beat(_ index: Ordinal) -> Rational? {
        guard let position = Int(exactly: index) else { return length }
        return starts.element(at: position) ?? length
    }

    public var words: Double {
        guard clock.isLive, !exit.whole, let length else { return 1 }
        return 1 - eased(Easing<Double>.depart, from: length - 0.3, over: 0.28)
    }

    public func eased(_ easing: Easing<Double>, from start: Rational, over span: Rational) -> Double {
        guard let instant = clock.instant else { return 1 }
        return Story.evaluated(easing, at: instant, from: start, over: span)
    }

    public var push: Double {
        guard clock.isLive else { return 1 }
        return eased(Easing<Double>.glide, from: 0, over: length ?? 10)
    }
}

extension Story.Stage {
    public static let inking: Rational = 0.12

    public static func cues(_ lines: [Range<Rational>]) -> [(from: Rational, until: Rational?)] {
        var following = lines[...]
        return lines.map { line in
            following = following.dropFirst()
            let from = line.lowerBound - inking
            return (from, following.first.map { Swift.max(from + 0.2, $0.lowerBound - inking) })
        }
    }
}

extension Story {
    static func evaluated(_ easing: Easing<Double>, at instant: Rational, from start: Rational, over span: Rational) -> Double {
        easing.evaluated(at: Double(instant - start), from: 0, over: Double(span))
    }
}
