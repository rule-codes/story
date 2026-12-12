public import Easing
public import Ordinal
public import Picture
public import Rational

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

    public func line(_ index: Ordinal) -> Rational {
        guard !lines.isEmpty else { return .zero }
        let position = Int(bitPattern: index)
        return position < lines.count ? lines[position].lowerBound : spoken
    }

    public func lines(_ range: ClosedRange<Ordinal>) -> [Rational] {
        let lower = Int(bitPattern: range.lowerBound)
        let upper = Int(bitPattern: range.upperBound)
        return (lower...upper).map { line(Ordinal(UInt($0))) }
    }

    public func beat(_ index: Ordinal) -> Rational? {
        let position = Int(bitPattern: index)
        if position < starts.count { return starts[position] }
        return length
    }

    public var ink: Double {
        guard clock.isLive, let length else { return 1 }
        return 1 - eased(Easing<Double>.depart, from: length - 0.8, over: 0.65)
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

    public var shift: Double {
        guard clock.isLive else { return 0 }
        let arriving = 1 - eased(Easing<Double>.settle, from: 0, over: 1.1)
        let leaving = length.map { eased(Easing<Double>.depart, from: $0 - 1, over: 1) } ?? 0
        return Self.travel * (arriving - leaving)
    }

    public func placed(width: Double) -> Picture.Transform? {
        guard isLive else { return nil }
        let half = width / 2
        return Picture.Transform(placing: .init([half, 40]), at: .init([half + shift, 40]), scale: Self.room)
    }

    public func shifted(by offset: Rational) -> Self {
        let next: Clock =
            switch clock {
            case .still:
                .still

            case .at(let instant):
                .at(instant + offset)
            }
        return Self(clock: next, length: length, lines: lines, starts: starts, entry: entry, exit: exit)
    }
}

extension Story.Stage {
    public static let inking: Rational = 0.12

    public static func cues(_ lines: [Range<Rational>]) -> [(from: Rational, until: Rational?)] {
        lines.indices.map { line in
            let from = lines[line].lowerBound - inking
            guard line + 1 < lines.count else { return (from, nil) }
            return (from, Swift.max(from + 0.2, lines[line + 1].lowerBound - inking))
        }
    }
}

extension Story {
    static func evaluated(_ easing: Easing<Double>, at instant: Rational, from start: Rational, over span: Rational) -> Double {
        easing.evaluated(at: Double(instant - start), from: 0, over: Double(span))
    }
}
