import Film
import IETF_RFC_5646
import ISO_14496_22_Test_Support
import Motion_Reel
import Ordinal
import Picture
import Rational
import Story
import Tempo
import Testing
import Titling
import Transcript

@Suite
struct `Story.Film Tests` {
    struct Tale: Story.Film {
        enum Theme: Hashable, Sendable {
            case box
        }

        var tempo: Tempo { Tempo.minute(60) }

        var words: Story.Words { Story.Words(.nl, ["one": "A b. | C d.", "two": "E f."]) }

        var body: some Story.Script<Theme> {
            Story.Act("act") {
                Story.Beat("one", in: `Place Tests`.Road()) {
                    Story.Line(.walks, .near)
                    Story.Line(.walks)
                }
                .leaving(by: .washes)
                Story.Beat("two", in: `Place Tests`.Road()) {
                    Story.Line(.walks)
                }
            }
        }
    }

    struct Read: Story.Film {
        var tempo: Tempo { Tempo.minute(60) }

        var timing: Story.Timing { .read(lead: 1, air: [0.5]) }

        var words: Story.Words { Story.Words(.nl, ["one": "{start} A b."]) }

        var translations: [Story.Words] { [Story.Words(.en, ["one": "{start} A letter."])] }

        var body: some Story.Script<Int> {
            Story.Act("act") {
                Story.Beat<Story.Scene, Int>("one", in: `Place Tests`.Road()) {
                    Story.Line(.walks, at: .mark("start"))
                }
                .at(.mark("start"))
            }
        }
    }

    static let face = ISO.`14496`.`22`.FontFile(
        sketches: [
            ISO.`14496`.`22`.Sketch(advance: 500, contours: [[(40, 0), (460, 0), (460, 700), (40, 700)]]),
            ISO.`14496`.`22`.Sketch(advance: 250),
        ],
        mapping: Swift.Dictionary(uniqueKeysWithValues: (0x20...0x7A).map { (UInt32($0), $0 == 0x20 ? UInt16(1) : UInt16(0)) })
    )

    static let style = Titling.Subtitle.Style(
        ink: Picture.Ink(font: face, size: 40, color: .black),
        measure: 1600,
        leading: 1.2,
        rows: 2,
        least: 0.5,
        opacity: 1,
        rise: 8,
        blur: (whole: 0, coming: 4),
        blend: .normal,
        ascent: 0.8,
        band: nil
    )

    static let paragraph = [
        Transcript.Word("A", over: 0.5..<0.8),
        Transcript.Word("b.", over: 0.9..<1.2),
    ]

    @Test
    func `a film that says nothing of its own is wide, told in tempo, in its one language`() {
        let film = Tale()
        #expect(film.format == .wide)
        #expect(film.timing == .tempo)
        #expect(film.languages == [film.words])
        #expect(film.words(in: .nl) == film.words)
        #expect(film.words(in: .en) == nil)
    }

    @Test
    func `subtitles stand in the middle, the letters' descent above the foot`() {
        let set = Tale().subtitles(Self.style)
        let descent = Self.style.descent * Self.style.ink.size
        #expect(set.place == Picture.Plane.Point<2>([960, 0.95 * 1080 - descent]))
        #expect(set.style.ink.size == Self.style.ink.size)
    }

    @Test
    func `a film's cut draws every beat, the next one washed in over the one before`() throws {
        let film = Tale()
        let schedule = film.schedule(Story.Voice(estimating: film.words.script(film.keys)))
        let cut = film.cut(schedule, over: .black, face: Self.face, subtitles: Self.style)
        #expect(cut.parts.layers.map(\.content.key) == ["one", "two"])
        #expect(cut.proofs.parts.keys.sorted() == ["one", "two"])
        let reel = cut.reel
        let rate = cut.format.rate
        let second = schedule.beats.layers[1].lifetime.lowerBound
        let washing = try #require(rate.index(at: second).exactly(Int.self))
        let kept = Picture.Kept()
        let washed = try reel.picture(at: Ordinal(UInt(washing + 6)), keeping: kept)
        let settled = try reel.picture(at: Ordinal(UInt(washing + 90)), keeping: kept)
        #expect(washed.elements.count > settled.elements.count)
        _ = try reel.picture(at: 30, keeping: kept)
    }

    static func frame(_ last: Story.Beat<Story.Scene, Int>, first: Bool = false, at instant: (Range<Rational>) -> Rational) throws -> Picture {
        let words = Story.Words(.nl, ["one": "A b.", "two": "E f."])
        let script = Story.Screenplay(
            tempo: Tempo.minute(60),
            beats: [Story.Beat("one", in: `Place Tests`.Road()).leaving(by: .washes), last]
        )
        let schedule = Story.Schedule(script, words: words, voice: Story.Voice(estimating: words.script(["one", "two"])))
        let cut = schedule.cut(.wide, over: .black, face: Self.face, subtitles: Self.style, at: Picture.Plane.Point<2>([960, 1000]))
        let shown = try #require(first ? schedule.beats.layers.first : schedule.beats.layers.last).lifetime
        let frame = try #require(cut.format.rate.index(at: instant(shown)).exactly(UInt.self))
        return try cut.reel.picture(at: Ordinal(frame), keeping: Picture.Kept())
    }

    @Test
    func `the words of a beat that rests stay to its last frame, and of one that does not go before it`() throws {
        let beat = Story.Beat<Story.Scene, Int>("two", in: `Place Tests`.Road())
        let spoken = try Self.frame(beat, at: { ($0.lowerBound + $0.upperBound) * .half })
        #expect(try Self.frame(beat.resting(), at: { $0.upperBound - 0.05 }) == spoken)
        #expect(try Self.frame(beat, at: { $0.upperBound - 0.05 }) != spoken)
    }

    @Test
    func `the words of a beat go before the next of its passage, and stay where the passage is washed over`() throws {
        let beat = Story.Beat<Story.Scene, Int>("two", in: `Place Tests`.Road()).continued().leaving(by: .washes)
        let middle = { (shown: Range<Rational>) in (shown.lowerBound + shown.upperBound) * .half }
        let end = { (shown: Range<Rational>) in shown.upperBound - 0.05 }
        #expect(try Self.frame(beat, at: end) == Self.frame(beat, at: middle))
        #expect(try Self.frame(beat, first: true, at: end) != Self.frame(beat, first: true, at: middle))
    }

    @Test
    func `a beat with no words washes in over the words of the one before`() throws {
        let silent = Story.Beat<Story.Scene, Int>("none", in: `Place Tests`.Road())
        let washing = try Self.frame(silent, at: { $0.lowerBound + 0.1 })
        let washed = try Self.frame(silent, at: { $0.lowerBound + 2 })
        #expect(washing != washed)
        #expect(washed == Picture([]))
    }

    @Test
    func `a beat without subtitles shows none of its words, and those of the one before wash out`() throws {
        let beat = Story.Beat<Story.Scene, Int>("two", in: `Place Tests`.Road())
        let middle = { (shown: Range<Rational>) in (shown.lowerBound + shown.upperBound) * .half }
        #expect(try Self.frame(beat, at: middle) != Picture([]))
        #expect(try Self.frame(beat.unsubtitled(), at: middle) == Picture([]))
        #expect(try Self.frame(beat.unsubtitled(), at: { $0.lowerBound + 0.1 }) != Picture([]))
    }

    @Test
    func `only a film told as it is read has a read, and its schedule comes from it`() throws {
        #expect(try Tale().read([Self.paragraph]) == nil)
        #expect(try Tale().schedule(read: [Self.paragraph]) == nil)
        let film = Read()
        let read = try #require(try film.read([Self.paragraph]))
        #expect(read.lead == 1 && read.air == [0.5])
        #expect(read.marks["start"] != nil)
        let schedule = try #require(try film.schedule(read: [Self.paragraph]))
        #expect(schedule.beats.layers.count == 1)
        #expect(schedule.length == read.length)
    }
}
