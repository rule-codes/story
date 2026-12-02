#if Watercolor
    public import Story
    public import Watercolor
    public import Rate
    public import Rational
    public import Threefry

    extension Story.Stage {

        /// Builds a timed ``Watercolor/Wet`` bleed for `drops`, each begun ``lead`` early but none before the first
        /// frame, dry when it would have been, and draining with the ink under `transition`, done before the final
        /// frame at `frameRate`.
        public func wet(
            _ drops: [Watercolor.Wet.Drop],
            seed: Threefry.Key,
            frameRate: Rate,
            sink delay: Rational = .zero,
            _ transition: Story.Transition = .page
        ) -> Watercolor.Wet {
            let timedDrops = drops.enumerated().map { index, drop in
                var drop = drop
                if let start = drop.start {
                    let dry = Swift.max(start - Self.lead + drop.span, 0.3)
                    let begun = Swift.max(start - Self.lead, 0)
                    drop.start = begun
                    drop.span = dry - begun
                }
                drop.drain = transition.draining
                if let leaving = sink(transition), let length {
                    drop.sink = Swift.min(
                        leaving + delay + 0.03 * Rational(index),
                        length - frameRate.period - drop.drain
                    )
                } else {
                    drop.sink = nil
                }
                return drop
            }
            return Watercolor.Wet(timedDrops, seed: seed, clock: clock.instant)
        }
    }
#endif
