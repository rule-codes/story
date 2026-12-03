public import Rational

extension Story.Beat {

    /// Collects an act's beats in order.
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
            beats.flatMap { $0 }
        }
    }
}

extension Story.Beat where Scene == Story.Scene {

    /// A beat set in `place`: the camera opens on `opening`, and each line of the words brings the turn and the
    /// framing `lines` gives it, in order.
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

    /// This beat with `theme` playing under it.
    public func theme(_ theme: Theme?) -> Self {
        var beat = self
        beat.theme = theme
        return beat
    }

    /// This beat in `mood`, which sets its theme's level.
    public func mood(_ mood: Story.Mood) -> Self {
        var beat = self
        beat.mood = mood
        return beat
    }

    /// This beat held `bars` longer after its last line.
    public func hold(_ bars: Rational) -> Self {
        var beat = self
        beat.hold = bars
        return beat
    }

    /// This beat as one passage with the beat before it: one picture, one stage.
    public func continued() -> Self {
        var beat = self
        beat.continuity = .continues
        return beat
    }

    /// This beat holding its last frame, never fading.
    public func resting() -> Self {
        var beat = self
        beat.ending = .rests
        return beat
    }

    /// This beat saying only `lines` of its words.
    public func saying(_ lines: Range<Int>) -> Self {
        var beat = self
        beat.lines = lines
        return beat
    }

    /// This beat starting at `anchor`, in a film that follows its read as recorded.
    public func at(_ anchor: Story.Anchor) -> Self {
        var beat = self
        beat.anchor = anchor
        return beat
    }

    /// This beat giving way to the next by `way`, whatever its place's own way is; the next comes in by it.
    public func leaving(by way: Story.Transition.Way) -> Self {
        var beat = self
        beat.way = way
        return beat
    }

    /// This beat without subtitles: its place shows what is said, as titles that stand while their lines are said.
    public func unsubtitled() -> Self {
        var beat = self
        beat.subtitled = false
        return beat
    }

    /// This beat under `name`, where two beats say the same words.
    public func named(_ name: Swift.String) -> Self {
        var beat = self
        beat.name = name
        return beat
    }
}
