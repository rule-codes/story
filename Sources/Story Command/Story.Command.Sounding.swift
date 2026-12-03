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
            public let mix: @Sendable (Story.Command.Told<Theme>) throws -> Signal<Float>
            public let ducked: @Sendable (Story.Command.Told<Theme>) throws -> (open: Signal<Float>, ducked: Signal<Float>)
            public let apart: @Sendable (Story.Command.Told<Theme>) throws -> (voice: Signal<Float>, under: Signal<Float>)
            public let effects: (@Sendable (Story.Command.Told<Theme>) throws -> (voice: Signal<Float>, effects: Signal<Float>))?

            public init(
                mix: @escaping @Sendable (Story.Command.Told<Theme>) throws -> Signal<Float>,
                ducked: @escaping @Sendable (Story.Command.Told<Theme>) throws -> (open: Signal<Float>, ducked: Signal<Float>),
                apart: @escaping @Sendable (Story.Command.Told<Theme>) throws -> (voice: Signal<Float>, under: Signal<Float>),
                effects: (@Sendable (Story.Command.Told<Theme>) throws -> (voice: Signal<Float>, effects: Signal<Float>))? = nil
            ) {
                self.mix = mix
                self.ducked = ducked
                self.apart = apart
                self.effects = effects
            }
        }
    }
#endif
