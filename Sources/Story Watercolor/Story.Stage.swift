#if Watercolor
    public import Story
    public import Watercolor
    public import Rate
    public import Rational
    public import Threefry

    extension Story.Stage {

        private static let shortest: Rational = 0.3
        private static let stagger: Rational = 0.03

        public var held: Bool { clock.isLive && entry == .holds }

        public var washed: Bool { clock.isLive && entry == .washes }

        public func down(_ begun: Rational, washes: Story.Stage.Washes = .released, _ transition: Story.Transition = .page) -> Bool {
            guard clock.isLive else { return false }
            if spreads(transition), begun < Story.Transition.Gather.spread { return true }
            return (washes == .kept && entry == .holds) || (entry == .washes && begun < Story.Transition.Wash.span)
        }

        public func spreads(_ transition: Story.Transition) -> Bool { clock.isLive && transition.gathers && entry == .drains }

        public func sinks(washes: Story.Stage.Washes = .released) -> Bool {
            length != nil && !exit.whole && washes == .released
        }

        public func wet(
            _ drops: [Watercolor.Wet.Drop],
            seed: Threefry.Key,
            frameRate: Rate,
            sink delay: Rational = .zero,
            _ transition: Story.Transition = .page,
            washes: Story.Stage.Washes = .released
        ) -> Watercolor.Wet {
            let draining = draining(transition)
            let timedDrops = drops.enumerated().map { index, drop in
                var drop = drop
                if let start = drop.start {
                    let dry = Swift.max(start - Self.lead + drop.span, Self.shortest)
                    let begun = Swift.max(start - Self.lead, -Story.Transition.fallen)
                    drop.span = dry - begun
                    drop.start = down(begun, washes: washes, transition) ? -drop.span : begun
                }
                drop.drain = draining
                if sinks(washes: washes), !transition.gathers, let leaving = sink(transition), let length {
                    let gone = length + Story.Transition.gone
                    let sinking = Swift.min(leaving + delay + Self.stagger * Rational(index), gone - 2 * frameRate.period)
                    drop.sink = sinking
                    drop.drain = gone - sinking
                } else {
                    drop.sink = nil
                }
                return drop
            }
            return Watercolor.Wet(timedDrops, seed: seed, clock: clock.instant)
        }
    }
#endif
