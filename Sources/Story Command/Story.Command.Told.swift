#if Command
    public import Story
    public import Path
    public import Signal
    import Product_Macro

    extension Story.Command {
        @Memberwise
        public struct Told<Theme: Hashable & Sendable>: Sendable {
            public let schedule: Story.Schedule<Story.Scene, Theme>
            public let read: Story.Read?
            public let voice: Signal<Float>
            public let tracks: [Path]
            public let caching: Story.Command.Caching
        }
    }
#endif
