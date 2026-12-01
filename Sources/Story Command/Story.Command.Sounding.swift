#if Command
    public import Signal
    public import Story

    extension Story.Command {
        /// How a film's sound is made: its mix, and the music before and after it gives way under the voice, which a
        /// review measures the ducking's depth from. Each is made only when asked for.
        public struct Sounding<Theme: Hashable & Sendable>: Sendable {
            public let mix: @Sendable (Story.Command.Told<Theme>) throws -> Signal<Float>
            public let ducked: @Sendable (Story.Command.Told<Theme>) throws -> (open: Signal<Float>, ducked: Signal<Float>)

            public init(
                mix: @escaping @Sendable (Story.Command.Told<Theme>) throws -> Signal<Float>,
                ducked: @escaping @Sendable (Story.Command.Told<Theme>) throws -> (open: Signal<Float>, ducked: Signal<Float>)
            ) {
                self.mix = mix
                self.ducked = ducked
            }
        }
    }
#endif
