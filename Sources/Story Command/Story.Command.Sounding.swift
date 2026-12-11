#if Command
    public import Signal
    public import Story

    extension Story.Command {
        public struct Sounding<Theme: Hashable & Sendable>: Sendable {
            public let mix: @Sendable (Story.Command.Told<Theme>) throws(Story.Command.Error) -> Signal<Float>
            public let ducked: @Sendable (Story.Command.Told<Theme>) throws(Story.Command.Error) -> (open: Signal<Float>, ducked: Signal<Float>)
            public let apart: @Sendable (Story.Command.Told<Theme>) throws(Story.Command.Error) -> (voice: Signal<Float>, under: Signal<Float>)
            public let effects: (@Sendable (Story.Command.Told<Theme>) throws(Story.Command.Error) -> (voice: Signal<Float>, effects: Signal<Float>))?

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
