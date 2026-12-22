#if Command
    public import Story
    public import Path
    public import Signal

    extension Story.Command {
        public struct Told<Theme: Hashable & Sendable>: Sendable {
            public let schedule: Story.Schedule<Story.Scene, Theme>
            public let read: Story.Read?
            public let voice: Signal<Float>
            public let tracks: [Path]

            public init(schedule: Story.Schedule<Story.Scene, Theme>, read: Story.Read?, voice: Signal<Float>, tracks: [Path]) {
                self.schedule = schedule
                self.read = read
                self.voice = voice
                self.tracks = tracks
            }
        }
    }
#endif
