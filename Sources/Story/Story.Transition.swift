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

        public init(
            travel: Double,
            arrive: Rational,
            leave: Rational,
            arriving: Easing<Double>,
            leaving: Easing<Double>,
            breathe: Double,
            fade: Rational,
            faded: Rational
        ) {
            self.travel = travel
            self.arrive = arrive
            self.leave = leave
            self.arriving = arriving
            self.leaving = leaving
            self.breathe = breathe
            self.fade = fade
            self.faded = faded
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
}

extension Story.Stage {

    /// When the ink and the washes begin to leave a finite passage under `transition`, `fade` before its end, or
    /// `nil` when it rests.
    public func sink(_ transition: Story.Transition) -> Rational? {
        length.map { $0 - transition.fade }
    }

    /// Ink opacity under `transition`: 1 until `fade` before the passage ends, gone `faded` before it does.
    public func ink(_ transition: Story.Transition) -> Double {
        guard clock.isLive, let start = sink(transition) else { return 1 }
        return 1 - eased(transition.leaving, from: start, over: transition.draining)
    }

    /// Where a live passage sits on a frame of `width` under `transition`, or `nil` for a still.
    public func placed(width: Double, _ transition: Story.Transition) -> Picture.Transform? {
        guard clock.isLive else { return nil }
        let arriving = 1 - eased(transition.arriving, from: 0, over: transition.arrive)
        let leaving =
            length.map {
                eased(transition.leaving, from: $0 - transition.leave, over: transition.leave)
            } ?? 0
        let half = width / 2
        let scale = Self.room * (1 + transition.breathe * (arriving + leaving))
        return Picture.Transform(
            placing: .init([half, 40]),
            at: .init([half + transition.travel * (arriving - leaving), 40]),
            scale: scale
        )
    }
}
