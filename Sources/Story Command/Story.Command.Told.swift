#if Command
    public import Story
    public import Path
    public import Signal

    extension Story.Command {
        /// What a told film's sound is made from: the film as it is laid, its read where it follows one, the
        /// recorded voice and the files its request names.
        public struct Told<Theme: Hashable & Sendable>: Sendable {
            public let schedule: Story.Schedule<Story.Scene, Theme>
            public let read: Story.Read?
            public let voice: Signal<Float>
            public let tracks: [Path]
        }
    }
#endif
