import Dependency
import Film
import IETF_RFC_5646
import Ordinal
import Picture
import Rational
import Standard_Library_Extensions_Test_Support
import Story
import Testing

@Suite
struct `Place Tests` {
    enum Theme: Hashable, Sendable {
        case box
    }

    struct Room: Story.Place {
        enum Turn: Hashable, Sendable {
            case enters
            case sits
            case leaves
        }

        @Dependency(\.moment) var moment
        @Dependency(\.stage) var stage
        @Dependency(\.format) var format

        func making(over: [Picture.Element]) -> Picture.Making {
            Picture.Making { _ in picture(over: over) }
        }

        func picture(over: [Picture.Element]) -> Picture {
            let moved = Picture.Transform.translation(x: stage.clock.seconds ?? -1, y: moment.at(Turn.enters).map(Story.seconds) ?? .infinity)
            let sized = Picture.Transform.translation(x: format.size.width.underlying, y: moment.at(Road.Turn.walks).map(Story.seconds) ?? .infinity)
            return Picture([.group(Picture.Group(Picture([.group(Picture.Group(Picture(over), transform: sized))]), transform: moved))])
        }

        static func expected(seconds: Double, enters: Double, width: Double) -> Picture {
            let moved = Picture.Transform.translation(x: seconds, y: enters)
            let sized = Picture.Transform.translation(x: width, y: .infinity)
            return Picture([.group(Picture.Group(Picture([.group(Picture.Group(Picture([]), transform: sized))]), transform: moved))])
        }
    }

    struct Road: Story.Place {
        enum Turn: Hashable, Sendable {
            case walks
        }

        func making(over: [Picture.Element]) -> Picture.Making {
            Picture.Making { _ in Picture(over) }
        }
    }

    static let words = Story.Words(
        .nl,
        [
            "one": "A b c. | D e f g.",
            "two": "I j k l m.",
            "three": "P q.",
        ]
    )

    static func s(_ seconds: Double) -> Rational { Rational(floatLiteral: seconds) }

    static let voice = Story.Voice<Swift.String>([
        "one": [s(0.5)..<s(1.6), s(2.4)..<s(3.0)],
        "two": [s(6.0)..<s(8.1)],
        "three": [s(11.0)..<s(11.8)],
    ])

    static let script = Story.Screenplay<Story.Scene, Theme>(tempo: Tempo.minute(72)) {
        Story.Act("in") {
            Story.Beat("one", in: Room(), opening: .wide) {
                Story.Line(.enters, .near)
                Story.Line(.sits)
            }
            .theme(.box)
            Story.Beat("two", in: Room()) {
                Story.Line(.leaves, .on(Picture.Plane.Point<2>([10, 20]), zoom: 3))
            }
            .continued()
        }
        Story.Act("out") {
            Story.Beat("three", in: Road(), opening: .wide) {
                Story.Line(.walks)
            }
            .hold(1)
        }
    }

    static var schedule: Story.Schedule<Story.Scene, Theme> {
        Story.Schedule(script, words: words, voice: voice)
    }

    @Test
    func `acts keep their beats in order and by name`() {
        #expect(Self.script.beats.map(\.name) == ["one", "two", "three"])
        #expect(Self.script.beats(ofAct: "in") == 0..<2)
        #expect(Self.script.beats(ofAct: "out") == 2..<3)
        #expect(Self.script.beats(ofAct: "after") == nil)
        #expect(Story.Screenplay<Int, Int>(tempo: Tempo.minute(60), acts: []).beats.isEmpty)
        #expect(Self.script.beats[1].continues)
        #expect(Self.script.beats[0].theme == .box)
        #expect(Self.script.beats[2].hold == 1)
    }

    @Test
    func `a moment holds each turn of its passage at the line that carries it`() throws {
        let schedule = Self.schedule
        let moment = try #require(schedule.moment(1, at: .zero))
        let first = schedule.beats.layers[0]
        let second = schedule.beats.layers[1]
        func at(_ instant: Rational) -> Rational { instant - first.lifetime.lowerBound }
        #expect(moment.at(Room.Turn.enters) == at(first.content.lines.layers[0].lifetime.lowerBound))
        #expect(moment.at(Room.Turn.sits) == at(first.content.lines.layers[1].lifetime.lowerBound))
        #expect(moment.at(Room.Turn.leaves) == at(second.content.lines.layers[0].lifetime.lowerBound))
    }

    @Test
    func `a moment carries the lines of its beat that were never heard, for a card`() {
        let text = Story.Words(.nl, ["one": "A b c. | D e f g.", "two": "I j k l m.", "three": "P q. | Card line."])
        var heard = Self.voice
        heard.lines["three"] = [Self.s(11.0)..<Self.s(11.8), nil]
        let schedule = Story.Schedule(Self.script, words: text, voice: heard)
        #expect(schedule.moment(2, at: .zero)?.card == [["Card", "line."]])
        #expect(schedule.moment(0, at: .zero)?.card.isEmpty == true)
    }

    @Test
    func `a place asks for its own turns and never finds another place's`() throws {
        let schedule = Self.schedule
        let moment = try #require(schedule.moment(0, at: .zero))
        #expect(moment.at(Road.Turn.walks) == nil)
        #expect(moment.eased(.glide, after: Road.Turn.walks, over: 1) == 0)
        #expect(schedule.moment(0, at: nil)?.eased(.glide, after: Road.Turn.walks, over: 1) == 1)
        #expect(!moment.taken(Story.Framing.Cue(at: 5, framing: .near), from: Road.Turn.walks))
        #expect(moment.at(Room.Turn.enters) != nil)
    }

    @Test
    func `framings are taken a little before their lines and a script's own point wins`() throws {
        let schedule = Self.schedule
        let moment = try #require(schedule.moment(0, at: .zero))
        let first = schedule.beats.layers[0]
        #expect(moment.framings.map(\.framing) == [.wide, .near, .on(Picture.Plane.Point<2>([10, 20]), zoom: 3)])
        #expect(moment.framings[0].at == 0)
        #expect(moment.framings[1].at == first.content.lines.layers[0].lifetime.lowerBound - first.lifetime.lowerBound - Story.Moment.anticipation)
        let shots = moment.shots { _ in Picture.Plane.Point<2>([1, 2]) }
        #expect(shots.map(\.zoom) == [1, 1.3, 3])
        #expect(shots[1].subject == Picture.Plane.Point<2>([1, 2]))
        #expect(shots[2].subject == Picture.Plane.Point<2>([10, 20]))
    }

    @Test
    func `a continued beat that opens on a framing of its own cuts to it, and the beat before never glides toward it`() throws {
        let script = Story.Screenplay<Story.Scene, Theme>(tempo: Tempo.minute(72)) {
            Story.Act("in") {
                Story.Beat("one", in: Room(), opening: .wide) {
                    Story.Line(.enters, .near)
                }
                Story.Beat("two", in: Room(), opening: .detail) {
                    Story.Line(.leaves, .close)
                }
                .continued()
            }
            Story.Act("out") {
                Story.Beat("three", in: Road(), opening: .wide)
            }
        }
        let schedule = Story.Schedule(script, words: Self.words, voice: Self.voice)
        let before = try #require(schedule.moment(0, at: .zero))
        #expect(before.framings.map(\.framing) == [.wide, .near])
        #expect(before.at(Room.Turn.leaves) != nil)
        let after = try #require(schedule.moment(1, at: .zero))
        #expect(after.framings.map(\.framing) == [.detail, .close])
        #expect(after.at(Room.Turn.enters) != nil)
        #expect(after.shots { _ in Picture.Plane.Point<2>([1, 2]) }.first == Story.Camera.Shot(at: 0, zoom: 2.2, subject: Picture.Plane.Point<2>([1, 2])))
    }

    @Test
    func `a place made once outside any frame reads each frame's own inputs`() throws {
        let room = Room()
        let early = Story.Moment(stage: Story.Stage(clock: .at(1), length: 10), turns: [.init(Room.Turn.enters, at: 3)])
        let late = Story.Moment(stage: Story.Stage(clock: .at(7), length: 10), turns: [.init(Room.Turn.enters, at: 5)])
        #expect(try room.picture(early, on: .wide) == Room.expected(seconds: 1, enters: 3, width: 1920))
        #expect(try room.picture(late, on: .portrait) == Room.expected(seconds: 7, enters: 5, width: 1080))
        #expect(try room.making(over: []).picture(Picture.Kept()) == Room.expected(seconds: -1, enters: .infinity, width: 1920))
    }

    @Test(.hang)
    func `frames drawn at once on several threads each see only their own inputs`() async {
        let room = Room()
        let wrong = await withTaskGroup(of: Bool.self) { group in
            for frame in 0..<400 {
                group.addTask {
                    let instant = Rational(frame)
                    let moment = Story.Moment(
                        stage: Story.Stage(clock: .at(instant), length: 1000),
                        turns: [.init(Room.Turn.enters, at: instant * 2)]
                    )
                    let format: Motion.Format = frame % 2 == 0 ? .wide : .portrait
                    let width: Double = frame % 2 == 0 ? 1920 : 1080
                    let drawn: Picture?
                    do throws(Typesetting.Error) {
                        drawn = try room.picture(moment, on: format)
                    } catch {
                        drawn = nil
                    }
                    return drawn != Room.expected(seconds: Double(frame), enters: Double(frame * 2), width: width)
                }
            }
            var count = 0
            for await bad in group where bad { count += 1 }
            return count
        }
        #expect(wrong == 0)
    }

    @Test
    func `a film is its tempo and the acts its body declares`() {
        struct Tale: Story.Film {
            typealias Theme = `Place Tests`.Theme

            var tempo: Tempo { Tempo.minute(72) }

            var words: Story.Words { `Place Tests`.words }

            var body: some Story.Script<Theme> {
                Story.Act("in") {
                    Story.Beat("one", in: Room(), opening: .wide) {
                        Story.Line(.enters, .near)
                    }
                    Story.Beat("one", in: Room()).named("again").continued()
                }
                Story.Act("out") {
                    Story.Beat("three", in: Road())
                }
            }
        }
        let tale = Tale()
        #expect(tale.screenplay.beats.map(\.name) == ["one", "again", "three"])
        #expect(tale.keys == ["one", "three"])
        #expect(tale.format == .wide)
        #expect(tale.schedule(`Place Tests`.voice).beats.layers.count == 3)
    }

    @Test
    func `a schedule laid by its maker keeps the instants it was given`() {
        let schedule = Story.Schedule(Self.script, starts: [0, 4, 9], lines: [[1..<2, Self.s(2.5)..<3], [5..<6], []], end: 12)
        #expect(schedule.beats.layers.map(\.lifetime.lowerBound) == [0, 4, 9])
        #expect(schedule.beats.layers.map(\.duration) == [4, 5, 3])
        #expect(schedule.beats.layers[1].content.lines.layers.map(\.lifetime.lowerBound) == [5])
        #expect(schedule.beats.span?.upperBound == 12)
        #expect(schedule.length == 12)
        #expect(Story.Schedule(Self.script, starts: [], lines: [], end: 0).length == 0)
    }

    @Test
    func `a walk strides only while it is under way`() {
        let stage = Story.Stage(clock: .at(1), length: 10)
        let walking = stage.walk(from: 0.5, over: 2, between: 0, and: 100)
        #expect(walking.isWalking)
        #expect(walking.position > 0 && walking.position < 100)
        let arrived = Story.Stage(clock: .at(5), length: 10).walk(from: 0.5, over: 2, between: 0, and: 100)
        #expect(!arrived.isWalking)
        #expect(arrived.position == 100)
    }

    struct Shore: Story.Place {
        enum Turn: Hashable, Sendable {}

        var way: Story.Transition.Way { .washes }

        func making(over: [Picture.Element]) -> Picture.Making {
            Picture.Making { _ in Picture(over) }
        }
    }

    @Test
    func `a beat leaves by the way it names, or else by its place's, and the next comes by it`() {
        let script = Story.Screenplay<Story.Scene, Theme>(tempo: Tempo.minute(72)) {
            Story.Act("in") {
                Story.Beat("one", in: Shore()).theme(.box)
                Story.Beat("two", in: Shore()).leaving(by: .holds).theme(.box)
                Story.Beat("three", in: Room()).theme(.box)
            }
        }
        let schedule = Story.Schedule(script, words: Self.words, voice: Self.voice)
        #expect(schedule.moment(0, at: .zero)?.stage.entry == .drains)
        #expect(schedule.moment(0, at: .zero)?.stage.exit == .washes)
        #expect(schedule.moment(1, at: .zero)?.stage.entry == .washes)
        #expect(schedule.moment(1, at: .zero)?.stage.exit == .holds)
        #expect(schedule.moment(2, at: .zero)?.stage.entry == .holds)
        #expect(schedule.moment(2, at: .zero)?.stage.exit == .drains)
        #expect(Room().way == .drains)
    }

    struct Cliff: Story.Place {
        enum Turn: Hashable, Sendable {}

        var leaving: Story.Transition.Gather.Share? { .init(0.25, 0.75) }

        func making(over: [Picture.Element]) -> Picture.Making {
            Picture.Making { _ in Picture(over) }
        }
    }

    @Test
    func `a scene keeps the point its place leaves at, for the scene after it to come from`() {
        #expect(Story.Scene(Cliff()).leaving == .init(0.25, 0.75))
        #expect(Story.Scene(Shore()).leaving == nil)
    }

    @Test
    func `a calm transition fades the ink earlier than a page`() {
        let stage = Story.Stage(clock: .at(9), length: 10)
        #expect(stage.ink(.calm) < stage.ink(.page))
        #expect(Story.Stage(clock: .at(5), length: 10).ink(.calm) == 1)
        #expect(Story.Stage.still.placed(width: 1920, .calm) == nil)
    }
}

extension `Place Tests` {
    @Test
    func `a window rig holds its subject at the middle of the frame at any zoom`() {
        let rig = Story.Camera.Rig.window(.wide)
        let subject = Picture.Plane.Point<2>([300, 900])
        let shots = [Story.Camera.Shot(at: 0, zoom: 1.2, subject: subject)]
        let camera = Story.Camera(rig, push: 0, shots: shots, at: 0)
        let expected = Picture.Transform(rows: [
            [1.2, 0, 960 - 300 * 1.2],
            [0, 1.2, 540 - 900 * 1.2],
        ])
        #expect(camera.transform(depth: 1) == expected)
    }

    @Test
    func `a camera with a lie lays what it frames smaller and moved on the frame`() {
        let rig = Story.Camera.Rig.window(.wide)
        let subject = Picture.Plane.Point<2>([300, 900])
        let shots = [Story.Camera.Shot(at: 0, zoom: 1.2, subject: subject)]
        var camera = Story.Camera(rig, push: 0, shots: shots, at: 0)
        camera.lie = Story.Lie(scale: 0.5, offset: .init(x: 40, y: 200))
        let expected = Picture.Transform(rows: [
            [0.6, 0, 0.5 * (960 - 300 * 1.2) + 40],
            [0, 0.6, 0.5 * (540 - 900 * 1.2) + 200],
        ])
        #expect(camera.transform(depth: 1) == expected)
        #expect(Story.Lie.asMade.transform == Picture.Transform(rows: [[1, 0, 0], [0, 1, 0]]))
    }

    @Test func `a title fades in from its moment, out before the passage's end, and is whole on a still`() {
        func shown(_ showing: Story.Title.Showing, at instant: Rational) -> Double {
            showing.opacity(on: Story.Stage(clock: .at(instant), length: 10))
        }
        #expect(([0, 2.5, 4] as [Rational]).map { shown(.fadingIn(from: 2, over: 1), at: $0) } == [0, 0.5, 1])
        #expect(([5, 7.5, 9] as [Rational]).map { shown(.fadingOut(before: 2, over: 1), at: $0) } == [1, 0.5, 0])
        #expect(Story.Title.Showing.fadingIn(from: 2, over: 1).opacity(on: .still) == 1)
        #expect(([1, 2, 2.5, 4, 5.5, 6, 7] as [Rational]).map { shown(.between(from: 2, until: 6, over: 1), at: $0) } == [0, 0, 0.5, 1, 0.5, 0, 0])
        #expect(([1.9, 2, 5.9, 6] as [Rational]).map { shown(.between(from: 2, until: 6, over: 0), at: $0) } == [0, 1, 1, 0])
    }

    @Test func `a title shows while its lines are said, from before the passage or to its end where none is named`() {
        func shown(_ showing: Story.Title.Showing, at instant: Rational) -> Double {
            showing.opacity(on: Story.Stage(clock: .at(instant), length: 10, lines: [1..<3, 4..<5, 6..<8]))
        }
        let instants: [Rational] = [0, 3.5, 4, 4.5, 5.5, 6, 7]
        #expect(instants.map { shown(.said(from: nil, until: 1, over: 1), at: $0) } == [1, 0.5, 0, 0, 0, 0, 0])
        #expect(instants.map { shown(.said(from: 1, until: 2, over: 1), at: $0) } == [0, 0, 0, 0.5, 0.5, 0, 0])
        #expect(instants.map { shown(.said(from: 2, until: nil, over: 0), at: $0) } == [0, 0, 0, 0, 0, 1, 1])
        #expect(shown(.said(from: 3, until: nil, over: 0), at: 9) == 0)
        #expect(shown(.said(from: 0, until: 3, over: 0), at: 9) == 1)
        #expect(instants.map { shown(.said(from: 0, until: 1, over: 0), at: $0) } == [0, 1, 0, 0, 0, 0, 0])
    }

    @Test func `a title leaves with the ink, whatever its showing`() {
        let title = Story.Title([.init("Yard", size: 120, baseline: 540)], .fadingIn(from: 0, over: 1))
        let leaving = Story.Stage(clock: .at(9.5), length: 10)
        #expect(title.opacity(on: Story.Stage(clock: .at(5), length: 10), .page) == 1)
        #expect(title.opacity(on: leaving, .page) == leaving.ink(.page))
        #expect(title.opacity(on: leaving, .page) < 1)
        #expect(title.opacity(on: Story.Stage(clock: .at(10 - Story.Transition.page.faded), length: 10), .page) < 0.001)
        #expect(title.opacity(on: .still, .calm) == 1)
    }

    @Test func `a place that cannot be set says why`() {
        struct Unset: Story.Place {
            enum Turn: Hashable, Sendable {}

            func making(over: [Picture.Element]) -> Picture.Making {
                Picture.Making { _ throws(Typesetting.Error) in throw .size }
            }
        }
        #expect(throws: Typesetting.Error.size) { try Unset().picture(.still, on: .wide) }
    }

    @Test func `a proof with no length is a film of no length`() {
        let proof = Story.Proof(name: "none", format: .wide, length: -1) { _ in Picture() }
        #expect(proof.film(over: .black, face: `Story.Film Tests`.face).parts.span == 0..<0)
    }

    @Test func `a proof is a place with its turns one after another, and its still`() throws {
        let proof = Story.Proof("room", Room(), turns: [.enters, .leaves])
        #expect(proof.length == Story.Proof.lead + 2 * Story.Proof.spacing + Story.Proof.tail)
        let turns = [Story.Moment.Turn(Room.Turn.enters, at: 1), Story.Moment.Turn(Room.Turn.leaves, at: 2.5)]
        func expected(_ stage: Story.Stage) throws -> Picture {
            try Room().picture(Story.Moment(stage: stage, turns: turns, framings: [Story.Framing.Cue(at: 0, framing: .wide)]), on: .wide)
        }
        #expect(try proof.picture(3) == expected(Story.Stage(clock: .at(3), length: proof.length)))
        #expect(try proof.picture(nil) == expected(.still))
    }
}
