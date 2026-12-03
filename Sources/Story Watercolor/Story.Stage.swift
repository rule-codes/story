#if Watercolor
    public import Story
    public import Watercolor
    public import Rate
    public import Rational
    public import Threefry

    extension Story.Stage {

        /// Whether what stays is there from the passage's first frame: the passage before held it.
        public var held: Bool { clock.isLive && entry == .holds }

        /// Whether the passage is washed in down the page: its painting is there from the first frame, under the wash.
        public var washed: Bool { clock.isLive && entry == .washes }

        /// Whether a wash that would begin at `begun` is there from the first frame instead, in a layer that is
        /// `staying` or not: what stays in a passage that was held, and every wash of a passage's own arrival
        /// where the passage is washed in down the page, which uncovers it.
        public func down(_ begun: Rational, staying: Bool = false) -> Bool {
            guard clock.isLive else { return false }
            return (staying && entry == .holds) || (entry == .washes && begun < Story.Transition.Wash.span)
        }

        /// Whether the washes of a layer that is `staying` or not sink as the passage leaves: not in a passage
        /// that leaves whole, and never those of a layer that stays.
        public func sinks(staying: Bool = false) -> Bool {
            length != nil && !exit.whole && !staying
        }

        /// Builds a timed ``Watercolor/Wet`` bleed for `drops`, each begun ``lead`` early but none more than
        /// `Story.Transition.fallen` before the first frame, dry when it would have been, and draining from when the
        /// ink begins to leave under `transition` until `Story.Transition.gone` after the passage's end: a trace of
        /// each wash is there on the first frame and on the last, so no frame of bare paper stands between two
        /// passages. The washes of a layer that is `staying` do not drain, and those that `down(_:staying:)` names
        /// are dry from the first frame.
        public func wet(
            _ drops: [Watercolor.Wet.Drop],
            seed: Threefry.Key,
            frameRate: Rate,
            sink delay: Rational = .zero,
            _ transition: Story.Transition = .page,
            staying: Bool = false
        ) -> Watercolor.Wet {
            let draining = draining(transition)
            let timedDrops = drops.enumerated().map { index, drop in
                var drop = drop
                if let start = drop.start {
                    let dry = Swift.max(start - Self.lead + drop.span, 0.3)
                    let begun = Swift.max(start - Self.lead, -Story.Transition.fallen)
                    drop.span = dry - begun
                    drop.start = down(begun, staying: staying) ? -drop.span : begun
                }
                drop.drain = draining
                if sinks(staying: staying), let leaving = sink(transition), let length {
                    // Each wash begins to sink a little after the one before it, and all are gone together.
                    let gone = length + Story.Transition.gone
                    let sinking = Swift.min(leaving + delay + 0.03 * Rational(index), gone - 2 * frameRate.period)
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
