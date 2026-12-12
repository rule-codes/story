public import Rational

extension Story.Beat {

    @resultBuilder
    public enum Builder {
        public static func buildExpression(_ beat: Story.Beat<Scene, Theme>) -> [Story.Beat<Scene, Theme>] {
            [beat]
        }

        public static func buildBlock(_ beats: [Story.Beat<Scene, Theme>]...) -> [Story.Beat<Scene, Theme>] {
            beats.flatMap { $0 }
        }

        public static func buildOptional(_ beats: [Story.Beat<Scene, Theme>]?) -> [Story.Beat<Scene, Theme>] {
            beats ?? []
        }

        public static func buildEither(first beats: [Story.Beat<Scene, Theme>]) -> [Story.Beat<Scene, Theme>] {
            beats
        }

        public static func buildEither(second beats: [Story.Beat<Scene, Theme>]) -> [Story.Beat<Scene, Theme>] {
            beats
        }

        public static func buildArray(_ beats: [[Story.Beat<Scene, Theme>]]) -> [Story.Beat<Scene, Theme>] {
            var joined: [Story.Beat<Scene, Theme>] = []
            joined.reserveCapacity(beats.reduce(0) { $0 + $1.count })
            for part in beats { joined.append(contentsOf: part) }
            return joined
        }
    }
}

extension Story.Beat where Scene == Story.Scene {

    public init<P: Story.Place>(
        _ words: Swift.String,
        in place: P,
        opening: Story.Framing? = nil,
        @Story.Line<P.Turn>.Builder lines: () -> [Story.Line<P.Turn>] = { [] }
    ) {
        self.init(words, scene: Story.Scene(place, opening: opening, lines: lines()), theme: nil)
    }
}

extension Story.Beat {

    public func theme(_ theme: Theme?) -> Self {
        var beat = self
        beat.theme = theme
        return beat
    }

    public func mood(_ mood: Story.Mood) -> Self {
        var beat = self
        beat.mood = mood
        return beat
    }

    public func hold(_ bars: Rational) -> Self {
        var beat = self
        beat.hold = bars
        return beat
    }

    public func continued() -> Self {
        var beat = self
        beat.continuity = .continues
        return beat
    }

    public func resting() -> Self {
        var beat = self
        beat.ending = .rests
        return beat
    }

    public func saying(_ lines: Range<Int>) -> Self {
        var beat = self
        beat.lines = lines
        return beat
    }

    public func at(_ anchor: Story.Anchor) -> Self {
        var beat = self
        beat.anchor = anchor
        return beat
    }

    public func leaving(by way: Story.Transition.Way) -> Self {
        var beat = self
        beat.way = way
        return beat
    }

    public func unsubtitled() -> Self {
        var beat = self
        beat.subtitled = false
        return beat
    }

    public func named(_ name: Swift.String) -> Self {
        var beat = self
        beat.name = name
        return beat
    }
}
