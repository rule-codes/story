public import Easing
public import Ordinal
public import Picture
public import Rational

extension Story {

    /// Timing context for a single passage: its clock, optional finite length, spoken lines, and beat starts.
    public struct Stage: Sendable, Hashable {
        public var clock: Clock
        /// Finite duration of the passage, or `nil` when it rests without fading out.
        public var length: Rational?
        public var lines: [Range<Rational>]
        public var starts: [Rational]
        /// The way the passage comes: the way the passage before it leaves by.
        public var entry: Story.Transition.Way
        /// The way the passage leaves.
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

    /// Whether this stage is animating in time rather than rendered as a still.
    public var isLive: Bool { clock.isLive }

    /// End time of the last spoken line, or `0` if none.
    public var spoken: Rational { lines.last?.upperBound ?? .zero }

    /// Start time of spoken line `index`, or `spoken` past the last line.
    public func line(_ index: Ordinal) -> Rational {
        guard !lines.isEmpty else { return .zero }
        let position = Int(bitPattern: index)
        return position < lines.count ? lines[position].lowerBound : spoken
    }

    /// Start times of spoken lines across `range`.
    public func lines(_ range: ClosedRange<Ordinal>) -> [Rational] {
        let lower = Int(bitPattern: range.lowerBound)
        let upper = Int(bitPattern: range.upperBound)
        return (lower...upper).map { line(Ordinal(UInt($0))) }
    }

    /// Start time of beat `index` within this passage, or `length` if past the end, `nil` for a passage that rests.
    public func beat(_ index: Ordinal) -> Rational? {
        let position = Int(bitPattern: index)
        if position < starts.count { return starts[position] }
        return length
    }

    /// Ink opacity multiplier, fading out near the end of a finite passage.
    public var ink: Double {
        guard clock.isLive, let length else { return 1 }
        return 1 - eased(Easing<Double>.depart, from: length - 0.8, over: 0.65)
    }

    /// Subtitle opacity multiplier, fading out near the end of a finite passage. A passage that leaves whole
    /// keeps its words to its last frame: they go when the passage is washed over.
    public var words: Double {
        guard clock.isLive, !exit.whole, let length else { return 1 }
        return 1 - eased(Easing<Double>.depart, from: length - 0.3, over: 0.28)
    }

    /// Evaluates `easing` over `[start, start + span]` at this stage's clock (or `1` for stills).
    public func eased(_ easing: Easing<Double>, from start: Rational, over span: Rational) -> Double {
        guard let instant = clock.instant else { return 1 }
        return Story.evaluated(easing, at: instant, from: start, over: span)
    }

    /// Camera push progress across the passage.
    public var push: Double {
        eased(Easing<Double>.glide, from: 0, over: length ?? 10)
    }

    /// Horizontal arrival/departure travel offset during live playback.
    public var shift: Double {
        guard clock.isLive else { return 0 }
        let arriving = 1 - eased(Easing<Double>.settle, from: 0, over: 1.1)
        let leaving = length.map { eased(Easing<Double>.depart, from: $0 - 1, over: 1) } ?? 0
        return Self.travel * (arriving - leaving)
    }

    /// Transform placing a live passage on a frame of `width`, or `nil` for a still.
    public func placed(width: Double) -> Picture.Transform? {
        guard isLive else { return nil }
        let half = width / 2
        return Picture.Transform(placing: .init([half, 40]), at: .init([half + shift, 40]), scale: Self.room)
    }

    /// Returns a copy of this stage with its live clock shifted by `offset`.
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
    /// How long before its line a word comes in.
    public static var inking: Rational { 0.12 }

    /// When the words of each of `lines` stand on the frame: from a little before the line is heard until the
    /// next line's words come in, and never less than a fifth of a second. The last line's words have no end
    /// of their own (nil): they stay until their passage leaves.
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
