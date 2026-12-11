public import Easing
public import Picture
public import Rational

extension Story {

    public struct Transition: Sendable {
        public var travel: Double
        public var arrive: Rational
        public var leave: Rational
        public var arriving: Easing<Double>
        public var leaving: Easing<Double>
        public var breathe: Double
        public var fade: Rational
        public var faded: Rational
        public var rest: Rational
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

    public var draining: Rational { fade - faded }

    public static let least: Rational = 0.6

    public static let parting: Rational = 0.25

    public static let gone: Rational = 0.04

    public static let fallen: Rational = 0.04

    public func rested(_ rest: Rational) -> Self {
        var transition = self
        transition.rest = rest
        return transition
    }

    public func gathering() -> Self {
        var transition = self
        transition.gathers = true
        return transition
    }
}

extension Story.Stage {

    public func sink(_ transition: Story.Transition) -> Rational? {
        guard let length else { return nil }
        let start = length - transition.fade
        guard transition.rest > 0 else { return start }
        return Swift.max(start, Swift.min(spoken + transition.rest, length - transition.faded - Story.Transition.least))
    }

    public func draining(_ transition: Story.Transition) -> Rational {
        guard let length, let start = sink(transition) else { return transition.draining }
        return length - transition.faded - start
    }

    public func ink(_ transition: Story.Transition) -> Double {
        guard clock.isLive, !exit.whole, !transition.gathers, let start = sink(transition) else { return 1 }
        return 1 - eased(transition.leaving, from: start, over: draining(transition))
    }

    public func staying(_ transition: Story.Transition) -> Double {
        guard clock.isLive, exit == .drains, let length else { return 1 }
        return 1 - eased(Easing<Double>.glide, from: length - Story.Transition.parting + Story.Transition.gone, over: Story.Transition.parting)
    }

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
