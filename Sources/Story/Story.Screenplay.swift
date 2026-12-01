extension Story {

    /// A script set on its tempo: the music's clock and the acts, each an ordered run of beats, that a schedule is
    /// laid from.
    public struct Screenplay<Scene: Sendable, Theme: Hashable & Sendable>: Sendable {
        public var tempo: Tempo
        public var acts: [Story.Act<Scene, Theme>]

        public init(tempo: Tempo, acts: [Story.Act<Scene, Theme>]) {
            self.tempo = tempo
            self.acts = acts
        }

        public init(tempo: Tempo, beats: [Story.Beat<Scene, Theme>]) {
            self.init(tempo: tempo, acts: [Story.Act("", beats: beats)])
        }

        public init(
            tempo: Tempo,
            @Story.Act<Scene, Theme>.Builder _ acts: () -> [Story.Act<Scene, Theme>]
        ) {
            self.init(tempo: tempo, acts: acts())
        }
    }
}

extension Story.Screenplay {

    /// Every beat of the script, in order.
    public var beats: [Story.Beat<Scene, Theme>] {
        acts.flatMap(\.beats)
    }

    /// The beats of the act called `name`, as a range of `beats`.
    public func beats(ofAct name: Swift.String) -> Range<Int>? {
        var start = 0
        for act in acts {
            if act.name == name { return start..<(start + act.beats.count) }
            start += act.beats.count
        }
        return nil
    }
}
