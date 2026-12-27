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
import Timeline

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

    @Test(arguments: [1, Ordinal(UInt.max)])
    func `past the last beat a schedule has no beat, passage, stage or frame`(index: Ordinal) {
        let schedule = Self.silent
        #expect(schedule[0] == schedule.beats.layers[0])
        #expect(schedule[index] == nil)
        #expect(schedule.passage(of: index) == nil)
        #expect(schedule.stage(index, at: 0) == nil)
        #expect(schedule.last(index, at: Motion.Format.wide.rate) == nil)
        #expect(schedule.said("one", line: index) == nil)
    }

    @Test(arguments: [-3..<Int.max, -3..<1, 0..<2])
    func `a beat that says more lines than its words have says those there are`(lines: Range<Int>) {
        let schedule = Story.Schedule<Int, Int>(
            Story.Screenplay(tempo: Tempo.minute(60), beats: [Story.Beat("one", lines: lines, scene: 1, theme: 1)]),
            words: Self.words,
            voice: Story.Voice(["one": [0..<2]])
        )
        #expect(schedule.beats.layers[0].content.lines.layers.map(\.content.words) == [["A", "b."]])
        #expect(schedule.said("one", line: 0) == schedule.beats.layers[0].content.lines.layers[0].lifetime)
        #expect(schedule.said("one", line: Ordinal(UInt(Int.max))) == nil)
    }

    @Test
    func `a hold below zero takes from the air after a beat and never from its last line`() {
        func beats(_ hold: Rational) -> [Timeline.Layer<Story.Schedule<Int, Int>.Timed>] {
            Story.Schedule<Int, Int>(
                Story.Screenplay(tempo: Tempo.minute(60), beats: [Story.Beat("one", scene: 1, theme: 1, hold: hold), Story.Beat("one", scene: 2, theme: 1)]),
                words: Self.words,
                voice: Story.Voice(["one": [0..<2]])
            )
            .beats.layers
        }
        let held = beats(0)
        #expect(held.map(\.lifetime) == [0..<4, 4..<8])
        #expect(beats(0.25)[0].lifetime == 0..<5)
        #expect(beats(-0.25)[0].lifetime == 0..<3)
        #expect(beats(-10)[0].lifetime.upperBound == held[0].content.lines.layers[0].lifetime.upperBound)
    }

    @Test
    func `a proof every more frames than a beat has is its first frame alone`() throws {
        let proof = try #require(Self.silent.proofs(rate: Motion.Format.wide.rate, every: Cardinal(UInt.max))["one"])
        #expect(proof.sheets[0].frames == [0])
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
        func `a theme sounds over the beats that share it, louder and softer with their mood, and hands over to the next`() {
            func beat(_ name: Swift.String, _ theme: `Schedule Tests`.Theme?, _ mood: Story.Mood) -> Story.Beat<Int, `Schedule Tests`.Theme> {
                Story.Beat(name, scene: 1, theme: theme, mood: mood)
            }
            let schedule = Story.Schedule(
                Story.Screenplay(
                    tempo: Tempo.minute(60),
                    beats: [
                        beat("one", .box, .bright), beat("two", .box, .bright), beat("three", .box, .quiet), beat("four", .piano, .bright),
                        beat("five", nil, .bright), beat("six", .piano, .bright),
                    ]
                ),
                starts: [0, 10, 20, 30, 40, 50],
                lines: [],
                end: 60
            )
            let cues = schedule.cues([
                .box: Story.Motif(.restarts(from: -1), duration: 100),
                .piano: Story.Motif(.anchored(5, on: "five"), duration: 20, gain: 0.5),
            ])
            #expect(
                cues == [
                    Sound.Cue(of: .box, at: 1, from: 0, length: 19.2, rise: 0.05, fall: 0.4, gain: 1),
                    Sound.Cue(of: .box, at: 19.8, from: 18.8, length: 10.8, rise: 0.4, fall: 1.6, gain: 0.55),
                    Sound.Cue(of: .piano, at: 35, from: 0, length: 5.6, rise: 1.2, fall: 1.6, gain: 0.5),
                    Sound.Cue(of: .piano, at: 50, from: 15, length: 5, rise: 1.2, fall: 1.4, gain: 0.5),
                ]
            )
            #expect(schedule.cues([.piano: Story.Motif(.anchored(60, on: "none"), duration: 20)]).map(\.length) == [0, 0])
        }

        @Test
        func `tracks are ducked under the voice, each cue no longer than its motif`() throws {
            let rate = try Rate(4000)
            let schedule = `Schedule Tests`.schedule
            let take = try `Sound Tests`.tone(rate, seconds: 12, every: 16)
            let track = try `Sound Tests`.stereo(try `Sound Tests`.tone(rate, seconds: 60, every: 10))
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
