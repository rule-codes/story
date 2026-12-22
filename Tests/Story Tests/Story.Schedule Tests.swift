import Cardinal
import IETF_RFC_5646
import Motion
import Motion_Reel
import Ordinal
import Rate
import Rational
import Story
import Tempo
import Testing

#if Sound
    import Signal
    import Sound
    import Story_Sound
#endif

@Suite
struct `Story.Schedule Tests` {
    static let words = Story.Words(.nl, ["one": "A b."])

    static var silent: Story.Schedule<Int, Int> {
        Story.Schedule(
            Story.Screenplay(tempo: Tempo.minute(60), beats: [Story.Beat("one", scene: 1, theme: 1)]),
            words: words,
            voice: Story.Voice([:])
        )
    }

    @Test
    func `a schedule with no beats has no length`() {
        let schedule = Story.Schedule<Int, Int>(Story.Screenplay(tempo: Tempo.minute(60), beats: []), words: Self.words, voice: Story.Voice([:]))
        #expect(schedule.length == 0)
    }

    @Test
    func `a beat no voice is heard in lasts a bar and holds its words as its card`() {
        let schedule = Self.silent
        #expect(schedule.beats.layers[0].content.lines.layers.isEmpty)
        #expect(schedule.beats.layers[0].content.card == [["A", "b."]])
        #expect(schedule.length >= schedule.tempo.bar)
        #expect(schedule.instant(read: 3) == 3)
    }

    @Test
    func `a passage with no length has no last frame`() {
        let empty = Story.Schedule<Int, Int>(
            Story.Screenplay(tempo: Tempo.minute(60), beats: [Story.Beat("one", scene: 1, theme: 1)]),
            starts: [0],
            lines: [],
            end: 0
        )
        #expect(empty.last(0, at: Motion.Format.wide.rate) == nil)
    }

    @Test
    func `a proof of a beat is every so many of its frames, and its first thirty`() throws {
        let schedule = Self.silent
        let rate = Motion.Format.wide.rate
        let proof = try #require(schedule.proofs(rate: rate, every: 30)["one"])
        let count = try #require(rate.index(at: schedule.length).exactly(Int.self))
        #expect(proof.sheets.map(\.name) == ["beat", "first"])
        #expect(proof.sheets[0].frames == stride(from: 0, to: count, by: 30).map { Ordinal(UInt($0)) })
        #expect(proof.sheets[1].frames == (0..<30).map { Ordinal(UInt($0)) })
    }

    #if Sound
        @Test
        func `tracks are ducked under the voice, each cue no longer than its motif`() throws {
            let rate = try Rate(16_000)
            let schedule = `Schedule Tests`.schedule
            let take = try `Sound Tests`.tone(rate, seconds: 12, every: 64)
            let track = try `Sound Tests`.stereo(try `Sound Tests`.tone(rate, seconds: 60, every: 40))
            let motifs: [`Schedule Tests`.Theme: Story.Motif] = [
                .box: Story.Motif(.restarts(from: 0), duration: 60),
                .piano: Story.Motif(.restarts(from: 0), duration: 2),
            ]
            let (open, ducked) = try schedule.ducking([.box: track, .piano: track], motifs: motifs, voice: take)
            #expect(open.count == ducked.count && open != ducked)
            #expect(schedule.cues(motifs).filter { $0.source == .piano }.allSatisfy { $0.length <= Swift.max(0, 2 - $0.from) })
            #expect(throws: Story.Schedule<Int, `Schedule Tests`.Theme>.Error.missing(.piano)) {
                try schedule.ducking([.box: track], motifs: motifs, voice: take)
            }
        }
    #endif
}
