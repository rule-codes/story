extension Story {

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

extension Story.Act: Swift.Equatable where Scene: Swift.Equatable, Theme: Swift.Equatable {}
extension Story.Act: Swift.Hashable where Scene: Swift.Hashable, Theme: Swift.Hashable {}
