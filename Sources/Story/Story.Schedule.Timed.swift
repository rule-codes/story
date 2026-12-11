public import Timeline

extension Story.Schedule {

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
