public import Rational

extension Story {

    public struct Beat<Scene: Sendable, Theme: Hashable & Sendable>: Sendable {
        public var name: Swift.String
        public var words: Swift.String
        public var lines: Range<Int>?
        public var scene: Scene
        public var theme: Theme?
        public var mood: Story.Mood
        public var continuity: Continuity
        public var hold: Rational
        public var ending: Ending
        public var anchor: Story.Anchor?
        public var way: Story.Transition.Way?
        public var subtitled: Bool = true

        public init(
            _ words: Swift.String,
            lines: Range<Int>? = nil,
            name: Swift.String? = nil,
            scene: Scene,
            theme: Theme?,
            mood: Story.Mood = .warm,
            continuity: Continuity = .standalone,
            hold: Rational = 0,
            ending: Ending = .fades,
            anchor: Story.Anchor? = nil,
            way: Story.Transition.Way? = nil
        ) {
            self.name = name ?? words
            self.words = words
            self.lines = lines
            self.scene = scene
            self.theme = theme
            self.mood = mood
            self.continuity = continuity
            self.hold = hold
            self.ending = ending
            self.anchor = anchor
            self.way = way
        }
    }
}

extension Story.Beat {
    public var continues: Bool { continuity == .continues }
    public var rests: Bool { ending == .rests }
}

extension Story.Beat where Scene == Story.Scene {
    var leaves: Story.Transition.Way { way ?? scene.way }
}

extension Story.Beat: Swift.Equatable where Scene: Swift.Equatable, Theme: Swift.Equatable {}
extension Story.Beat: Swift.Hashable where Scene: Swift.Hashable, Theme: Swift.Hashable {}
