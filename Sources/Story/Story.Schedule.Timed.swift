public import Timeline

extension Story.Schedule {

    /// A beat as it is laid: the beat, the lines it says, each over the instants of the film it is heard, and the
    /// lines it was given that were never heard, which a card shows instead.
    public struct Timed: Sendable {
        public var beat: Story.Beat<Scene, Theme>
        public var lines: Timeline.Stack<Line>
        public var card: [[Swift.String]]

        public init(beat: Story.Beat<Scene, Theme>, lines: Timeline.Stack<Line>, card: [[Swift.String]]) {
            self.beat = beat
            self.lines = lines
            self.card = card
        }
    }
}
