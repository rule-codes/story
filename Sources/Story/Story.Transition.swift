public import Easing
public import Picture
public import Rational

extension Story {

    /// How a passage comes onto the frame and leaves it: how far the painting travels, how long it takes to
    /// arrive and to leave, how much it breathes while it does, and when its ink fades.
    public struct Transition: Sendable {
        public var travel: Double
        public var arrive: Rational
        public var leave: Rational
        public var arriving: Easing<Double>
        public var leaving: Easing<Double>
        public var breathe: Double
        public var fade: Rational
        public var faded: Rational
        /// The least time after a passage's last line before it begins to leave: what was said can be read and
        /// looked at before the page moves. A passage whose end comes sooner leaves faster, never later.
        public var rest: Rational
        /// Whether the painting gathers: it contracts to a point as a passage leaves by draining and spreads
        /// from that point as the next comes.
        public var gathers = false

        public init(
            travel: Double,
            arrive: Rational,
            leave: Rational,
            arriving: Easing<Double>,
            leaving: Easing<Double>,
            breathe: Double,
            fade: Rational,
            faded: Rational,
            rest: Rational = 0
        ) {
            self.travel = travel
            self.arrive = arrive
            self.leave = leave
            self.arriving = arriving
            self.leaving = leaving
            self.breathe = breathe
            self.fade = fade
            self.faded = faded
            self.rest = rest
        }
    }
}

extension Story.Transition {

    /// A page turned briskly: a long travel in about a second.
    public static let page = Self(
        travel: Story.Stage.travel,
        arrive: 1.1,
        leave: 1.0,
        arriving: .settle,
        leaving: .depart,
        breathe: 0,
        fade: 0.8,
        faded: 0.15
    )

    /// A page turned slowly: a short travel over two seconds, the painting breathing a little, the ink fading
    /// early.
    public static let calm = Self(
        travel: 64,
        arrive: 2.2,
        leave: 1.8,
        arriving: .glide,
        leaving: .glide,
        breathe: 0.012,
        fade: 1.5,
        faded: 0.15
    )
}

extension Story.Transition {

    /// How long the ink and the washes take to leave: from `fade` before the passage ends to `faded` before it.
    public var draining: Rational { fade - faded }

    /// The least time a passage takes to leave, however late its rest lets it begin.
    public static let least: Rational = 0.6

    /// How long what stays takes to go, whole, at the end of a passage that drains.
    public static let parting: Rational = 0.25

    /// How long after a passage's end what leaves it last would have gone, washes and what stays alike: a frame
    /// of most films. The cut takes the last trace of it, so the paper is never bare before the cut.
    public static let gone: Rational = 0.04

    /// How long before a passage's start its first washes fall, where it comes by draining: a frame of most
    /// films, so that its first frame is not bare paper either.
    public static let fallen: Rational = 0.04

    /// This transition with `rest` kept after a passage's last line before it begins to leave.
    public func rested(_ rest: Rational) -> Self {
        var transition = self
        transition.rest = rest
        return transition
    }

    /// This transition with its painting gathering at a cut.
    public func gathering() -> Self {
        var transition = self
        transition.gathers = true
        return transition
    }
}

extension Story.Stage {

    /// When the ink and the washes begin to leave a finite passage under `transition`: `fade` before its end,
    /// and not before the transition's rest after the last line, as far as that leaves it time to go; `nil`
    /// when it rests.
    public func sink(_ transition: Story.Transition) -> Rational? {
        guard let length else { return nil }
        let start = length - transition.fade
        guard transition.rest > 0 else { return start }
        return Swift.max(start, Swift.min(spoken + transition.rest, length - transition.faded - Story.Transition.least))
    }

    /// How long the ink and the washes take to leave under `transition`: from `sink(_:)` to `faded` before the
    /// passage ends.
    public func draining(_ transition: Story.Transition) -> Rational {
        guard let length, let start = sink(transition) else { return transition.draining }
        return length - transition.faded - start
    }

    /// Ink opacity under `transition`: 1 until the passage begins to leave, gone `faded` before it ends. A
    /// passage that leaves whole keeps its ink.
    public func ink(_ transition: Story.Transition) -> Double {
        // A painting that gathers keeps its ink: it leaves by contracting, and what it contracts to is seen whole.
        guard clock.isLive, !exit.whole, !transition.gathers, let start = sink(transition) else { return 1 }
        return 1 - eased(transition.leaving, from: start, over: draining(transition))
    }

    /// How much shows of what stays under `transition`, washes and lines alike: all of it while the rest leaves,
    /// and to the last frame where the passage holds it or leaves whole; where the passage drains it goes last,
    /// whole, and a trace of it is still there on the last frame: it would be gone `gone` after the passage's end.
    public func staying(_ transition: Story.Transition) -> Double {
        guard clock.isLive, exit == .drains, let length else { return 1 }
        return 1 - eased(Easing<Double>.glide, from: length - Story.Transition.parting + Story.Transition.gone, over: Story.Transition.parting)
    }

    /// Where a live passage sits on a frame of `width` under `transition`, or `nil` for a still. The painting
    /// travels only where the passage's way does: one that holds or washes comes and leaves in its place. The
    /// travel leads the fade by as much as the transition's own times do.
    public func placed(width: Double, _ transition: Story.Transition) -> Picture.Transform? {
        guard clock.isLive else { return nil }
        let arriving = entry.travels ? 1 - eased(transition.arriving, from: 0, over: transition.arrive) : 0
        let leaving: Double =
            if exit.travels, let length, let start = sink(transition) {
                eased(transition.leaving, from: start - (transition.leave - transition.fade), over: length - start + (transition.leave - transition.fade))
            } else {
                0
            }
        let half = width / 2
        let scale = Self.room * (1 + transition.breathe * (arriving + leaving))
        return Picture.Transform(
            placing: .init([half, 40]),
            at: .init([half + transition.travel * (arriving - leaving), 40]),
            scale: scale
        )
    }
}
