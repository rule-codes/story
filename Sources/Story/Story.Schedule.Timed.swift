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

extension Story.Schedule.Timed: Swift.Equatable where Scene: Swift.Equatable, Theme: Swift.Equatable {}
extension Story.Schedule.Timed: Swift.Hashable where Scene: Swift.Hashable, Theme: Swift.Hashable {}
