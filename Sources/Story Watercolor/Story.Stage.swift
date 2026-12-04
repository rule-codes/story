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

        /// Whether a wash that would begin at `begun` is there from the first frame instead, in a layer whose
        /// `washes` are kept or released: what stays in a passage that was held, and every wash of a passage's own
        /// arrival where the passage is washed in down the page, which uncovers it.
        public func down(_ begun: Rational, washes: Story.Stage.Washes = .released) -> Bool {
            guard clock.isLive else { return false }
            return (washes == .kept && entry == .holds) || (entry == .washes && begun < Story.Transition.Wash.span)
        }

        @available(*, deprecated, message: "rewrite: down($0, washes: ($1) ? .kept : .released)")
        public func down(_ begun: Rational, staying: Bool) -> Bool {
            down(begun, washes: staying ? .kept : .released)
        }

        /// Whether the washes of a layer whose `washes` are kept or released sink as the passage leaves: not in a
        /// passage that leaves whole, and never those of a layer that stays.
        public func sinks(washes: Story.Stage.Washes = .released) -> Bool {
            length != nil && !exit.whole && washes == .released
        }

        @available(*, deprecated, message: "rewrite: sinks(washes: ($0) ? .kept : .released)")
        public func sinks(staying: Bool) -> Bool {
            sinks(washes: staying ? .kept : .released)
        }

        /// Builds a timed ``Watercolor/Wet`` bleed for `drops`, each begun ``lead`` early but none more than
        /// `Story.Transition.fallen` before the first frame, dry when it would have been, and draining from when the
        /// ink begins to leave under `transition` until `Story.Transition.gone` after the passage's end: a trace of
        /// each wash is there on the first frame and on the last, so no frame of bare paper stands between two
        /// passages. The washes of a layer whose `washes` are kept do not drain, and those that `down(_:washes:)` names
        /// are dry from the first frame. Each wash begins to sink a little after the one before it, and all are gone
        /// together.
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
                    let dry = Swift.max(start - Self.lead + drop.span, 0.3)
                    let begun = Swift.max(start - Self.lead, -Story.Transition.fallen)
                    drop.span = dry - begun
                    drop.start = down(begun, washes: washes) ? -drop.span : begun
                }
                drop.drain = draining
                if sinks(washes: washes), let leaving = sink(transition), let length {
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

        @available(
            *,
            deprecated,
            message: "rewrite: wet($0, seed: $1, frameRate: $2, sink: $3, $4, washes: ($5) ? .kept : .released)"
        )
        public func wet(
            _ drops: [Watercolor.Wet.Drop],
            seed: Threefry.Key,
            frameRate: Rate,
            sink delay: Rational = .zero,
            _ transition: Story.Transition = .page,
            staying: Bool
        ) -> Watercolor.Wet {
            wet(drops, seed: seed, frameRate: frameRate, sink: delay, transition, washes: staying ? .kept : .released)
        }
    }
#endif
