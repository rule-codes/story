#if Command
    public import Signal
    public import Story

    extension Story.Command {
        public struct Sounding<Theme: Hashable & Sendable>: Sendable {
            public let mix: @Sendable (Story.Command.Told<Theme>) async throws(Story.Command.Error) -> Signal<Float>
            public let ducked: @Sendable (Story.Command.Told<Theme>) async throws(Story.Command.Error) -> (open: Signal<Float>, ducked: Signal<Float>)
            public let apart: @Sendable (Story.Command.Told<Theme>) async throws(Story.Command.Error) -> (voice: Signal<Float>, under: Signal<Float>)
            public let effects: (@Sendable (Story.Command.Told<Theme>) async throws(Story.Command.Error) -> (voice: Signal<Float>, effects: Signal<Float>))?

            public init<Failure: Swift.Error>(
                mix: @escaping @Sendable (Story.Command.Told<Theme>) async throws(Failure) -> Signal<Float>,
                ducked: @escaping @Sendable (Story.Command.Told<Theme>) async throws(Failure) -> (open: Signal<Float>, ducked: Signal<Float>),
                apart: @escaping @Sendable (Story.Command.Told<Theme>) async throws(Failure) -> (voice: Signal<Float>, under: Signal<Float>),
                effects: (@Sendable (Story.Command.Told<Theme>) async throws(Failure) -> (voice: Signal<Float>, effects: Signal<Float>))? = nil
            ) {
                self.mix = { told async throws(Story.Command.Error) in
                    do throws(Failure) { return try await mix(told) } catch { throw .sounding(error) }
                }
                self.ducked = { told async throws(Story.Command.Error) in
                    do throws(Failure) { return try await ducked(told) } catch { throw .sounding(error) }
                }
                self.apart = { told async throws(Story.Command.Error) in
                    do throws(Failure) { return try await apart(told) } catch { throw .sounding(error) }
                }
                if let effects {
                    self.effects = { told async throws(Story.Command.Error) in
                        do throws(Failure) { return try await effects(told) } catch { throw .sounding(error) }
                    }
                } else {
                    self.effects = nil
                }
            }
        }
    }
#endif
