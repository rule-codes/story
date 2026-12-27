import IETF_RFC_5646
import Picture
import Rational
import Story
import Testing
import Transcript

@Suite
struct `Read Tests` {
    typealias Room = `Place Tests`.Room

    enum Theme: Hashable, Sendable {
        case box
    }

    static func word(_ text: Swift.String, _ start: Double, _ end: Double) throws -> Transcript.Word {
        Transcript.Word(text, over: try Rational(exactly: start)..<(try Rational(exactly: end)))
    }

    static func read() throws -> Story.Read {
        Story.Read(
            [
                [try word("Er", 1, 1.25), try word("was", 1.25, 1.5), try word("eens", 1.5, 2), try word("een", 2, 2.25), try word("ezel.", 2.25, 3)],
                [try word("Hij", 6, 6.5), try word("liep,", 6.5, 7), try word("hij", 7.5, 8), try word("liep.", 8, 9)],
            ],
            lead: 2,
            air: [4, 3]
        )
    }

    static func script(_ second: Story.Anchor) -> Story.Screenplay<Story.Scene, Theme> {
        Story.Screenplay<Story.Scene, Theme>(tempo: Tempo.minute(72)) {
            Story.Act("all") {
                Story.Beat("one", in: Room(), opening: .wide) {
                    Story.Line(.enters, at: .after("ezel", in: 0))
                }
                .at(.film())
                Story.Beat("two", in: Room()) {
                    Story.Line(.sits, .on(Picture.Plane.Point<2>([10, 20]), zoom: 2), at: .after("liep", in: 1, occurrence: 1, delay: -0.5), over: 4)
                }
                .at(second)
            }
        }
    }

    @Test
    func `a read is laid after its lead with air after each paragraph`() throws {
        let read = try Self.read()
        #expect(read.instant(.start(0)) == 3)
        #expect(read.instant(.after("ezel", in: 0)) == 5)
        #expect(read.instant(.start(1)) == 12)
        #expect(read.instant(.after("liep", in: 1, occurrence: 1, delay: -0.5)) == 14.5)
        #expect(read.instant(.after("lamp", in: 1)) == nil)
        #expect(read.instant(.end(0)) == 5)
        #expect(read.instant(.end(1, delay: 1)) == 16)
        #expect(read.length == 18)
        #expect(read.laid.map(\.at) == [2, 10.5])
    }

    @Test
    func `beats start at their anchors and their lines happen at theirs`() throws {
        let schedule = try Story.Schedule(Self.script(.start(1)), read: Self.read())
        #expect(schedule.beats.layers.map(\.lifetime.lowerBound) == [0, 12])
        #expect(schedule.beats.layers.map(\.duration) == [12, 6])
        let moment = try #require(schedule.moment(1, at: .zero))
        #expect(moment.at(Room.Turn.sits) == 2.5)
        #expect(moment.framings.last == Story.Framing.Cue(at: 2.5, framing: .on(Picture.Plane.Point<2>([10, 20]), zoom: 2), span: 4))
        #expect(moment.shots { _ in Picture.Plane.Point<2>([0, 0]) }.last?.span == 4)
        #expect(moment.taken(Story.Framing.Cue(at: 2.5 - Story.Moment.anticipation, framing: .near), from: Room.Turn.sits))
        #expect(!moment.taken(Story.Framing.Cue(at: 2, framing: .near), from: Room.Turn.sits))
    }

    @Test
    func `an anchor the read does not have, or a beat out of order, is refused`() throws {
        #expect(throws: Story.Read.Error.missing(["two: \"liep\" (3) in paragraph 1"])) {
            try Story.Schedule(Self.script(.after("liep", in: 1, occurrence: 2)), read: Self.read())
        }
        let unanchored = Story.Screenplay<Story.Scene, Theme>(tempo: Tempo.minute(72)) {
            Story.Act("all") {
                Story.Beat("one", in: Room()) {
                    Story.Line(.enters)
                }
            }
        }
        #expect(throws: Story.Read.Error.missing(["one: no anchor", "one: no anchor"])) {
            try Story.Schedule(unanchored, read: Self.read())
        }
        #expect(throws: Story.Read.Error.order("two")) {
            try Story.Schedule(Self.script(.film(-1)), read: Self.read())
        }
    }

    static let marked = Story.Words(
        .nl,
        [
            "donkey": "{opening}Er was eens een ezel.{donkey}",
            "walk": "Hij liep,{first} {second}hij liep.{end}",
        ]
    )

    @Test
    func `a mark names the same moment as the word it is on`() throws {
        var read = try Self.read()
        read.marks = try Self.marked.marks()
        #expect(read.instant(.mark("opening")) == read.instant(.start(0)))
        #expect(read.instant(.mark("donkey")) == read.instant(.after("ezel", in: 0)))
        #expect(read.instant(.mark("first", delay: 0.5)) == read.instant(.after("liep", in: 1, delay: 0.5)))
        #expect(read.instant(.mark("second")) == 13.5)
        #expect(read.instant(.mark("end")) == read.instant(.after("liep", in: 1, occurrence: 1)))
        #expect(read.instant(.mark("lamp")) == nil)
    }

    @Test
    func `a mark that stands alone after a paragraph's last word is the paragraph's end`() throws {
        var read = try Self.read()
        read.marks = try Story.Words(.nl, ["donkey": "{opening} Er was eens een ezel.", "walk": "Hij liep, hij liep. {close}"]).marks()
        #expect(read.instant(.mark("opening")) == read.instant(.start(0)))
        #expect(read.instant(.mark("close")) == read.instant(.end(1)))
        #expect(read.instant(.mark("close")) == 15)
    }

    @Test
    func `a mark named twice is refused, and one the words do not have is missing`() throws {
        #expect(throws: Story.Read.Error.mark("here")) {
            try Story.Words(.nl, ["one": "Er{here} was{here}"]).marks()
        }
        var read = try Self.read()
        read.marks = try Self.marked.marks()
        #expect(throws: Story.Read.Error.missing(["two: mark {lamp}"])) {
            try Story.Schedule(Self.script(.mark("lamp")), read: read)
        }
    }

    @Test
    func `marks and pauses never reach the lines that are said`() {
        let words = Story.Words(.nl, ["one": "{a}Er was / eens{b} | {c} een ezel.{d}"])
        #expect(words.lines("one") == [["Er", "was", "eens"], ["een", "ezel."]])
    }

    @Test
    func `one script is laid on each language's own read by its marks`() throws {
        let english = Story.Words(
            .en,
            [
                "donkey": "{opening}Once there was a donkey.{donkey}",
                "walk": "He walked,{first} {second}he walked.{end}",
            ]
        )
        let read = try Story.Read(
            [
                [try Self.word("Once", 0, 0.5), try Self.word("there", 0.5, 1), try Self.word("was", 1, 1.5), try Self.word("a", 1.5, 2), try Self.word("donkey.", 2, 4)],
                [try Self.word("He", 5, 5.5), try Self.word("walked,", 5.5, 6), try Self.word("he", 7, 7.5), try Self.word("walked.", 7.5, 8)],
            ],
            lead: 2,
            air: [4, 3],
            words: english
        )
        let dutch = try Story.Read(try Self.read().paragraphs, lead: 2, air: [4, 3], words: Self.marked)
        let script = Story.Screenplay<Story.Scene, Theme>(tempo: Tempo.minute(72)) {
            Story.Act("all") {
                Story.Beat("one", in: Room(), opening: .wide) {
                    Story.Line(.enters, at: .mark("donkey"))
                }
                .at(.mark("opening"))
                Story.Beat("two", in: Room()) {
                    Story.Line(.sits, at: .mark("end"))
                }
                .at(.mark("second"))
            }
        }
        #expect(try Story.Schedule(script, read: dutch).beats.layers.map(\.lifetime.lowerBound) == [3, 13.5])
        #expect(try Story.Schedule(script, read: read).beats.layers.map(\.lifetime.lowerBound) == [2, 13])
    }
}
