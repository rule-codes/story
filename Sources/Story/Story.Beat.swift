public import Rational

extension Story {

    /// A single narrative beat pairing spoken text, a visual scene, and an optional musical theme.
    public struct Beat<Scene: Sendable, Theme: Hashable & Sendable>: Sendable {
        public var name: Swift.String
        public var words: Swift.String
        public var lines: Range<Int>?
        public var scene: Scene
        public var theme: Theme?
        public var mood: Story.Mood
        public var continuity: Continuity
        /// How many bars the beat holds after its last line.
        public var hold: Rational
        public var ending: Ending
        /// Where the beat starts in a film that follows its read as recorded.
        public var anchor: Story.Anchor?
        /// The way the beat gives way to the next, or nil for its place's own.
        public var way: Story.Transition.Way?
        /// Whether the beat's lines are set as subtitles; a beat whose place shows them as titles goes without.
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
