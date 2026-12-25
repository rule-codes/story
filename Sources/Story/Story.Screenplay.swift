extension Story {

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

    public var beats: [Story.Beat<Scene, Theme>] {
        guard acts.count != 1 else { return acts[0].beats }
        return acts.flatMap { $0.beats }
    }

    public func beats(ofAct name: Swift.String) -> Range<Int>? {
        var start = 0
        for act in acts {
            if act.name == name { return start..<(start + act.beats.count) }
            start += act.beats.count
        }
        return nil
    }
}

extension Story.Screenplay: Swift.Equatable where Scene: Swift.Equatable, Theme: Swift.Equatable {}
extension Story.Screenplay: Swift.Hashable where Scene: Swift.Hashable, Theme: Swift.Hashable {}
