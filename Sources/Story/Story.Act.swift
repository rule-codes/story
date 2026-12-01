extension Story {

    /// A named run of beats: a film is told in acts, and an act can be drawn and judged on its own.
    public struct Act<Scene: Sendable, Theme: Hashable & Sendable>: Sendable {
        public var name: Swift.String
        public var beats: [Story.Beat<Scene, Theme>]

        public init(_ name: Swift.String, beats: [Story.Beat<Scene, Theme>]) {
            self.name = name
            self.beats = beats
        }

        public init(
            _ name: Swift.String,
            @Story.Beat<Scene, Theme>.Builder _ beats: () -> [Story.Beat<Scene, Theme>]
        ) {
            self.init(name, beats: beats())
        }
    }
}
