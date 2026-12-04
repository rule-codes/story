#if Command
    public import Signal
    public import Story

    extension Story.Command {
        /// How a film's sound is made: its mix, the music before and after it gives way under the voice, which a
        /// review measures the ducking's depth from, and the voice and what lies under it as the mix adds them,
        /// which a review measures the voice's level over the rest from; and, for a sound with effects of its own,
        /// the voice and the effects alone as the mix adds them, which a review finds each effect in. Each is made
        /// only when asked for.
        public struct Sounding<Theme: Hashable & Sendable>: Sendable {
            public let mix: @Sendable (Story.Command.Told<Theme>) throws(Story.Command.Error) -> Signal<Float>
            public let ducked: @Sendable (Story.Command.Told<Theme>) throws(Story.Command.Error) -> (open: Signal<Float>, ducked: Signal<Float>)
            public let apart: @Sendable (Story.Command.Told<Theme>) throws(Story.Command.Error) -> (voice: Signal<Float>, under: Signal<Float>)
            public let effects: (@Sendable (Story.Command.Told<Theme>) throws(Story.Command.Error) -> (voice: Signal<Float>, effects: Signal<Float>))?

            /// A sound made by these; a failure that is not a `Story.Command.Error` is `.sound` with it as its reason.
            public init<Failure: Swift.Error>(
                mix: @escaping @Sendable (Story.Command.Told<Theme>) throws(Failure) -> Signal<Float>,
                ducked: @escaping @Sendable (Story.Command.Told<Theme>) throws(Failure) -> (open: Signal<Float>, ducked: Signal<Float>),
                apart: @escaping @Sendable (Story.Command.Told<Theme>) throws(Failure) -> (voice: Signal<Float>, under: Signal<Float>),
                effects: (@Sendable (Story.Command.Told<Theme>) throws(Failure) -> (voice: Signal<Float>, effects: Signal<Float>))? = nil
            ) {
                self.mix = { told throws(Story.Command.Error) in
                    do throws(Failure) { return try mix(told) } catch { throw .sounding(error) }
                }
                self.ducked = { told throws(Story.Command.Error) in
                    do throws(Failure) { return try ducked(told) } catch { throw .sounding(error) }
                }
                self.apart = { told throws(Story.Command.Error) in
                    do throws(Failure) { return try apart(told) } catch { throw .sounding(error) }
                }
                if let effects {
                    self.effects = { told throws(Story.Command.Error) in
                        do throws(Failure) { return try effects(told) } catch { throw .sounding(error) }
                    }
                } else {
                    self.effects = nil
                }
            }
        }
    }
#endif
