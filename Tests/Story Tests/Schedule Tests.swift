import IETF_RFC_5646
import Motion
import Ordinal
import Rational
import Story
import Testing
import Timeline
import Transcript

@Suite
struct `Schedule Tests` {
    enum Theme: Hashable, Sendable {
        case box
        case piano
    }

    static let words = Story.Words(
        .nl,
        [
            "one": "A b c. | D e f g. | H.",
            "two": "I j k l m. | N o.",
            "end": "P q. | Card line.",
        ]
    )

    static func s(_ seconds: Double) -> Rational { Rational(floatLiteral: seconds) }

    static let voice = Story.Voice<Swift.String>([
        "one": [s(0.5)..<s(1.6), s(1.62)..<s(3.0), s(4.1)..<s(4.6)],
        "two": [s(6.0)..<s(8.1), s(9.0)..<s(9.9)],
        "end": [s(11.0)..<s(11.8), nil],
    ])

    static let script = Story.Screenplay<Int, Theme>(
        tempo: Tempo.minute(72),
        beats: [
            Story.Beat("one", scene: 1, theme: .box),
            Story.Beat("two", lines: 0..<1, scene: 2, theme: .piano, mood: .quiet),
            Story.Beat("two", lines: 1..<2, name: "two again", scene: 3, theme: .piano, continuity: .continues),
            Story.Beat("end", scene: 4, theme: .box, ending: .rests),
        ]
    )

    static var schedule: Story.Schedule<Int, Theme> {
        Story.Schedule(script, words: words, voice: voice)
    }

    static func onBeat(_ instant: Rational) -> Bool {
        let position = Self.script.tempo.position(at: instant)
        return position == Rational(position.floor)
    }

    @Test
    func `beats start and lines land on the tempo's beats`() {
        for timed in Self.schedule.beats.layers {
            #expect(Self.onBeat(timed.lifetime.lowerBound))
            #expect(Self.onBeat(timed.lifetime.upperBound))
        }
        let first = Self.schedule.beats.layers[0].content.lines.layers
        #expect(Self.onBeat(first[0].lifetime.lowerBound))
        #expect(Self.onBeat(first[2].lifetime.lowerBound))
    }

    @Test
    func `a line said straight after another keeps its place in the take`() {
        let first = Self.schedule.beats.layers[0].content.lines.layers
        #expect(first[1].lifetime.lowerBound - first[0].lifetime.lowerBound == 1.12)
    }

    @Test
    func `a line after another lands no sooner than the gap after it`() {
        let script = Story.Screenplay<Int, Theme>(tempo: Tempo.minute(60), beats: [Story.Beat("one", scene: 1, theme: .box)])
        let words = Story.Words(.nl, ["one": "A b. | C d."])
        let voice = Story.Voice<Swift.String>(["one": [Self.s(0)..<Self.s(0.9), Self.s(2)..<Self.s(2.5)]])
        let lines = Story.Schedule(script, words: words, voice: voice).beats.layers[0].content.lines.layers
        #expect(lines[0].lifetime.upperBound == 1.9)
        #expect(lines[1].lifetime.lowerBound - lines[0].lifetime.upperBound >= Story.Schedule<Int, Theme>.gap)
        #expect(lines[1].lifetime.lowerBound == 3)
    }

    @Test
    func `a heard word no line matches belongs to the line it follows`() {
        func word(_ text: Swift.String, _ start: Double, _ end: Double) -> Transcript.Word {
            Transcript.Word(text, over: Self.s(start)..<Self.s(end))
        }
        let heard = Transcript([
            word("Er", 0, 0.3), word("was", 0.3, 0.6), word("zo", 0.6, 0.9),
            word("eens", 1.5, 1.8), word("een", 1.8, 2), word("ezel.", 2, 2.5), word("hoor", 2.5, 2.9),
        ])
        let voice = Story.Voice<Swift.String>([(key: "one", lines: [["Er", "was"], ["eens", "een", "ezel."]])], heard: heard)
        #expect(voice.lines["one"] == [Self.s(0)..<Self.s(0.9), Self.s(1.5)..<Self.s(2.9)])
    }

    @Test
    func `a beat lasts past its last line by the tail and lines follow in order`() {
        for timed in Self.schedule.beats.layers {
            let ats = timed.content.lines.layers.map(\.lifetime.lowerBound)
            #expect(ats == ats.sorted())
            if let last = timed.content.lines.layers.last {
                #expect(timed.lifetime.upperBound >= last.lifetime.upperBound + Story.Schedule<Int, Theme>.tail - Story.Schedule<Int, Theme>.tolerance)
            }
        }
    }

    @Test
    func `a line with no voice is the beat's card`() {
        let end = Self.schedule.beats.layers[3].content
        #expect(end.lines.layers.count == 1)
        #expect(end.card == [["Card", "line."]])
    }

    @Test
    func `continued beats are one passage and its stage counts from the first`() throws {
        let schedule = Self.schedule
        #expect(schedule.passage(of: 2) == 1...2)
        let stage = try #require(schedule.stage(2, at: .zero))
        #expect(stage.clock.instant == schedule.beats.layers[1].duration)
        #expect(stage.starts.count == 2)
        let rested = try #require(schedule.stage(3, at: 1))
        #expect(rested.length == nil)
        #expect(schedule.stage(0, at: nil)?.clock == .still)
    }

    @Test
    func `the way a beat leaves by is the way the next passage comes, and a passage leaves by its last beat's`() {
        let beats = Self.script.beats
        let script = Story.Screenplay<Int, Theme>(
            tempo: Self.script.tempo,
            beats: [beats[0].leaving(by: .washes), beats[1].leaving(by: .drains), beats[2].leaving(by: .holds), beats[3]]
        )
        let schedule = Story.Schedule(script, words: Self.words, voice: Self.voice)
        #expect(schedule.stage(0, at: .zero)?.entry == .drains)
        #expect(schedule.stage(0, at: .zero)?.exit == .washes)
        #expect(schedule.stage(1, at: .zero)?.entry == .washes)
        #expect(schedule.stage(1, at: .zero)?.exit == .holds)
        #expect(schedule.stage(2, at: .zero)?.entry == .washes)
        #expect(schedule.stage(3, at: .zero)?.entry == .holds)
        #expect(Self.schedule.stage(1, at: .zero)?.entry == .drains && Self.schedule.stage(1, at: .zero)?.exit == .drains)
    }

    @Test
    func `a beat's last frame starts less than a frame before the beat ends`() throws {
        let schedule = Self.schedule
        let rate = Motion.Format.wide.rate
        let last = try #require(schedule.last(1, at: rate))
        let length = schedule.beats.layers[1].duration
        #expect(last < length && length - last <= rate.period * 2)
    }

    @Test
    func `the voice is laid line by line without overlapping itself`() {
        let pieces = Self.schedule.voice().sorted { $0.at < $1.at }
        for (a, b) in zip(pieces, pieces.dropFirst()) {
            #expect(a.at + (a.take.upperBound - a.take.lowerBound) <= b.at)
        }
    }

    @Test
    func `an instant before the first line is as long before where that line is laid`() throws {
        let schedule = Self.schedule
        let first = try #require(schedule.voice().first)
        #expect(schedule.instant(read: first.take.lowerBound - 2) == first.at - 2)
    }

    @Test
    func `a line's words stay until the next line's come in, and the last line's until the passage leaves`() {
        let cues = Story.Stage.cues([Self.s(1)..<Self.s(2), Self.s(5)..<Self.s(6), Self.s(6.1)..<Self.s(8)])
        #expect(cues.map(\.from) == [Self.s(1) - Story.Stage.inking, Self.s(5) - Story.Stage.inking, Self.s(6.1) - Story.Stage.inking])
        #expect(cues[0].until == cues[1].from)
        #expect(cues[1].until == cues[2].from)
        #expect(cues[2].until == nil)
    }

    @Test
    func `a line is found where it is heard, through the beats that share its words`() throws {
        let schedule = Self.schedule
        let first = try #require(schedule.said("two", line: Ordinal(0)))
        let second = try #require(schedule.said("two", line: Ordinal(1)))
        #expect(first == schedule.beats.layers[1].content.lines.layers[0].lifetime)
        #expect(second == schedule.beats.layers[2].content.lines.layers[0].lifetime)
        #expect(first.upperBound <= second.lowerBound)
        #expect(schedule.said("two", line: Ordinal(2)) == nil)
        #expect(schedule.said("none", line: Ordinal(0)) == nil)
        let later = Story.Schedule<Int, Theme>(beats: Timeline.Stack([schedule.beats.layers[2]]), tempo: schedule.tempo)
        #expect(later.said("two", line: Ordinal(0)) == nil)
        #expect(later.said("two", line: Ordinal(1)) == second)
    }
}
