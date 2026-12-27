#if Watercolor
    import Dependency
    import Film
    import ISO_14496_22_Test_Support
    import Motion
    import Motion_Reel
    import Ordinal
    import Picture
    import Rate
    import Rational
    import Story
    import Story_Watercolor
    import Tempo
    import Testing
    import Threefry
    import Watercolor

    @Suite
    struct `Story.Painting Tests` {
        struct Dot: Watercolor.Painting, Hashable {
            var x: Double

            func paint(on sheet: inout Watercolor.Sheet) {
                if sheet.stage.instant != nil, sheet.stage.whole.isLive {
                    sheet.dot(Picture.Plane.Point<2>([x, 500]), 20)
                }
                sheet.line([Picture.Plane.Point<2>([x, 500]), Picture.Plane.Point<2>([x, 700])])
            }
        }

        struct Stroke: Watercolor.Painting {
            func paint(on sheet: inout Watercolor.Sheet) {
                sheet.line([Picture.Plane.Point<2>([100, 100]), Picture.Plane.Point<2>([300, 300])])
            }
        }

        struct Framed: Story.Painting.Place {
            enum Turn: Hashable, Sendable {
                case none
            }

            var body: Story.Painting.Scene {
                Stroke()
                Dot(x: 900)
                    .vignette(Watercolor.Vignette(center: Picture.Plane.Point<2>([200, 200]), rx: 40, ry: 40, seed: Threefry.Key(seed: 2)))
            }
        }

        struct Yard: Story.Painting.Place {
            enum Turn: Hashable, Sendable {
                case walks
            }

            var way: Story.Transition.Way { .holds }

            var body: Story.Painting.Scene {
                Dot(x: 500)
                Dot(x: 900).seed(3)
            }

            func events(on stage: Story.Stage) -> [Story.Event] { [Story.Event(Turn.walks, at: 1)] }
        }

        static let stage = Story.Stage(clock: .at(3), length: 10)

        static func picture(_ place: some Story.Place, stage: Story.Stage = Self.stage, transition: Story.Transition = .page) throws -> Picture {
            try withDependencies {
                $0.transition = transition
                $0.font = `Story.Film Tests`.face
            } operation: {
                try place.picture(Story.Moment(stage: stage), on: .wide)
            }
        }

        @Story.Painting.Scene.Builder
        static func seeds(wide: Bool) -> Story.Painting.Scene {
            if wide {
                Dot(x: 1).seed(1)
            }
            if wide {
                Dot(x: 2).camera(Story.Camera.Rig(.wide))
            } else {
                Story.Painting.Scene().seed(2)
            }
            for x in [3.0, 4.0] {
                Dot(x: x)
            }
        }

        @Test
        func `a scene written under if, else and for is set up by the last that says`() {
            #expect(Self.seeds(wide: true).setup.seed == 1)
            #expect(Self.seeds(wide: true).setup.rig == Story.Camera.Rig(.wide))
            #expect(Self.seeds(wide: false).setup.seed == 2)
            #expect(Self.seeds(wide: false).setup.rig == nil)
        }

        @Test
        func `a painting or a scene takes each setting of its own`() {
            let rig = Story.Camera.Rig(.wide)
            let point = Picture.Plane.Point<2>([1, 2])
            let shot = Story.Camera.Shot(at: 0, zoom: 2, subject: point)
            let pen = Watercolor.Pen()
            let vignette = Watercolor.Vignette.open(on: .wide, seed: 4)
            let dot = Dot(x: 1)
            #expect(dot.camera(rig).setup.rig == rig)
            #expect(dot.camera(rig, subject: { _ in point }).setup.subject?(Story.Framing.Cue(at: 0, framing: .wide)) == point)
            #expect(dot.shots([shot]).setup.shots == [shot])
            #expect(dot.drawn(with: pen).setup.pen != nil)
            #expect(dot.vignette(vignette).setup.vignette?.rx == 1920 * 0.47)
            let scene = Story.Painting.Scene(dot).seed(9)
            #expect(scene.shots([shot]).setup.shots == [shot])
            #expect(scene.drawn(with: pen).setup.pen != nil)
            #expect(scene.vignette(vignette).setup.vignette?.ry == 1080 * 0.45)
            #expect(scene.lying(Story.Lie(scale: 2)).setup.lie == Story.Lie(scale: 2))
            #expect(scene.pen(1).setup.seed == 9)
            #expect(scene.wet(Watercolor.Wet.Wash([], seed: 1, sink: 0)).setup.seed == 9)
            #expect(scene.pen(Watercolor.Pen.Entry(at: 1)).setup.seed == 9)
            #expect(scene.wet(Watercolor.Wet([], seed: Threefry.Key(seed: 1), clock: 0)).setup.seed == 9)
        }

        @Test
        func `a vignette of its own frames what is painted`() throws {
            #expect(Framed().body.setup.vignette?.rx == 40)
            #expect(try !Self.picture(Framed()).elements.isEmpty)
        }

        @Test
        func `a layer can stay when its passage leaves`() {
            let layer = Story.Painting.Layer(depth: 1) { Dot(x: 1) }
            #expect(layer.staying().stays && !layer.stays)
        }

        struct Layered: Story.Painting.Place {
            enum Turn: Hashable, Sendable {}

            var stays = true
            var drawn = true
            var wets: Rational?

            var body: Story.Painting.Scene {
                let layer = drawn ? Story.Painting.Layer(depth: 1) { Dot(x: 500) } : Story.Painting.Layer(depth: 1) { Dot(x: 500).undrawn() }
                let washed = wets.map { layer.wet([Watercolor.Wet.Drop(Picture.Plane.Point<2>([500, 500]), rx: 80, ry: 80, start: $0, span: 1)]) } ?? layer
                stays ? washed.staying() : washed
            }
        }

        struct Timed: Story.Painting.Place {
            enum Turn: Hashable, Sendable {}

            struct Plane: Watercolor.Painting {
                @Dependency(\.stage) var stage
                @Dependency(\.camera) var camera

                func paint(on sheet: inout Watercolor.Sheet) {
                    sheet.timed(stage, camera, depth: 1) { Dot(x: 500).paint(on: &$0) }
                }
            }

            var body: Story.Painting.Scene { Plane() }
        }

        @Test
        func `a layer that stays is already there where the passage before held it, and whole while the rest fades`() throws {
            let opening = Story.Stage(clock: .at(0.05), length: 10, entry: .holds)
            #expect(try Self.picture(Layered(), stage: opening) == Self.picture(Layered(drawn: false), stage: opening))
            let blank = Story.Stage(clock: .at(0.05), length: 10)
            #expect(try Self.picture(Layered(), stage: blank) != Self.picture(Layered(drawn: false), stage: blank))
            let held = Story.Stage(clock: .at(0.2), length: 10, entry: .holds)
            let drained = Story.Stage(clock: .at(0.2), length: 10)
            #expect(try Self.picture(Layered(wets: 0.7), stage: held) == Self.picture(Layered(wets: 0.65), stage: held))
            #expect(try Self.picture(Layered(wets: 0.7), stage: drained) != Self.picture(Layered(wets: 0.65), stage: drained))
            let leaving = Story.Stage(clock: .at(9.9), length: 10)
            #expect(try Self.picture(Layered(), stage: leaving) != Self.picture(Layered(stays: false), stage: leaving))
            #expect(try Self.picture(Timed(), stage: leaving) == Self.picture(Layered(stays: false), stage: leaving))
        }

        @Test
        func `a painting washed is the painting in its wash while the clock runs, and the bare painting in a still`() throws {
            struct Bare: Story.Painting.Place {
                enum Turn: Hashable, Sendable {}

                var washed: Bool

                var body: Story.Painting.Scene {
                    if washed {
                        Dot(x: 500).wet([Watercolor.Wet.Drop(Picture.Plane.Point<2>([500, 500]), rx: 80, ry: 80, start: 2.5, span: 2)])
                    } else {
                        Dot(x: 500)
                    }
                }
            }
            struct Empty: Story.Painting.Place {
                enum Turn: Hashable, Sendable {}

                var body: Story.Painting.Scene { Story.Painting.Scene() }
            }
            #expect(try Self.picture(Bare(washed: true), stage: .still) == Self.picture(Bare(washed: false), stage: .still))
            #expect(try Self.picture(Bare(washed: true)) != Self.picture(Bare(washed: false)))
            #expect(try Self.picture(Bare(washed: true)) != Self.picture(Empty()))
        }

        @Test
        func `a scene that names no pen is drawn with a quicker one than a pen's own`() throws {
            struct Drawn: Story.Painting.Place {
                enum Turn: Hashable, Sendable {}

                var pen: Watercolor.Pen?

                var body: Story.Painting.Scene {
                    let strokes = Watercolor.Group {
                        Stroke()
                        Stroke()
                        Stroke()
                    }
                    if let pen { strokes.drawn(with: pen) } else { strokes }
                }
            }
            let early = Story.Stage(clock: .at(0.1), length: 10)
            #expect(try Self.picture(Drawn(), stage: early) == Self.picture(Drawn(pen: Watercolor.Pen(gap: 0.03)), stage: early))
            #expect(try Self.picture(Drawn(), stage: early) != Self.picture(Drawn(pen: Watercolor.Pen()), stage: early))
        }

        struct Asker: Watercolor.Painting, Hashable {
            enum Question: Hashable {
                case seconds
                case instant
                case live
                case eased
                case whole
                case told(Double)
            }

            static let questions: [Question] = [.seconds, .instant, .live, .eased, .whole]

            var question: Question

            static func answer(_ question: Question, _ stage: Story.Stage) -> Double {
                switch question {
                case .seconds, .instant: stage.clock.seconds ?? -1
                case .live: stage.isLive ? 1 : 2
                case .eased: stage.eased(.glide, from: 1, over: 4)
                case .whole: stage.length.map(Story.seconds) ?? -1
                case .told(let answer): answer
                }
            }

            func paint(on sheet: inout Watercolor.Sheet) {
                let answer: Double =
                    switch question {
                    case .seconds: sheet.stage.seconds ?? -1
                    case .instant: sheet.stage.instant.map(Story.seconds) ?? -1
                    case .live: sheet.stage.isLive ? 1 : 2
                    case .eased: sheet.stage.eased(.glide, from: 1, over: 4)
                    case .whole: sheet.stage.whole.length.map(Story.seconds) ?? -1
                    case .told(let answer): answer
                    }
                sheet.line([Picture.Plane.Point<2>([100 + 10 * answer, 500]), Picture.Plane.Point<2>([100 + 10 * answer, 700])])
            }
        }

        struct Asking: Story.Painting.Place {
            enum Turn: Hashable, Sendable {}

            var question: Asker.Question
            var drawn: Bool

            var body: Story.Painting.Scene {
                if drawn { Asker(question: question) } else { Story.Painting.Scene(Asker(question: question)).undrawn() }
            }
        }

        @Test(arguments: Asker.questions, [true, false])
        func `what a painting asked its stage is what the stage is, and it is painted again where the answer is another`(question: Asker.Question, drawn: Bool) throws {
            let stages = [Story.Stage(clock: .at(2), length: 10), Story.Stage(clock: .at(3), length: 10), Story.Stage(clock: .at(3), length: 20), Story.Stage(clock: .still, length: 20)]
            let kept = Picture.Kept()
            for stage in stages + stages {
                let told = try Self.picture(Asking(question: .told(Asker.answer(question, stage)), drawn: drawn), stage: stage)
                #expect(try Asking(question: question, drawn: drawn).making(Story.Moment(stage: stage), on: .wide).picture(kept) == told)
            }
        }

        @Test
        func `a scene with no shots is framed as one shot of its whole frame`() throws {
            struct Shots: Story.Painting.Place {
                enum Turn: Hashable, Sendable {}

                var shots: [Story.Camera.Shot]

                var body: Story.Painting.Scene { Watercolor.Group { Story.Painting.Layer(depth: 1) { Dot(x: 500) } }.shots(shots) }
            }
            func shot(_ zoom: Double) -> Shots { Shots(shots: [Story.Camera.Shot(at: 0, zoom: zoom, subject: Story.Camera.Rig(.wide).centre)]) }
            #expect(try Self.picture(Shots(shots: [])) == Self.picture(shot(1)))
            #expect(try Self.picture(Shots(shots: [])) != Self.picture(shot(2)))
        }

        @Test
        func `a wash is down before a gathering passage has spread, or where one held or washed over it`() {
            let drained = Story.Stage(clock: .at(1), length: 10)
            #expect(drained.down(1, .page.gathering()) && !drained.down(1.1, .page.gathering()) && !drained.down(1))
            let held = Story.Stage(clock: .at(1), length: 10, entry: .holds)
            #expect(held.down(5, washes: .kept) && !held.down(0))
            let washed = Story.Stage(clock: .at(1), length: 10, entry: .washes)
            #expect(washed.down(1.2) && !washed.down(1.3))
            #expect(!Story.Stage.still.down(0, .page.gathering()))
        }

        @Test
        func `an undrawn or titled place keeps its way and events`() throws {
            let title = Story.Title([.init("A", size: 120, baseline: 540)], .fadingIn(from: 0, over: 1))
            let undrawn = Yard().undrawn()
            let titled = Yard().titled(title, ink: .black)
            #expect(undrawn.way == .holds && titled.way == .holds)
            #expect(undrawn.events(on: Self.stage).map(\.at) == [1])
            #expect(titled.events(on: Self.stage).map(\.at) == [1])
            #expect(undrawn.body.setup.seed == 3 && titled.body.setup.seed == 3)
            #expect(try !Self.picture(undrawn).elements.isEmpty)
            #expect(try Self.picture(titled) != Self.picture(Yard()))
        }

        @Test
        func `a gathering passage is painted as it pools, about the point it is given`() throws {
            let gathering = Story.Transition.page.gathering()
            let early = Story.Stage(clock: .at(0.3), length: 10)
            #expect(early.spreads(gathering) && !early.spreads(.page))
            let pooled = try Self.picture(Yard(), stage: early, transition: gathering)
            #expect(try pooled != Self.picture(Yard(), stage: early))
            let pointed = try withDependencies {
                $0.gather.coming = .init(0.2, 0.2)
            } operation: {
                try Self.picture(Yard(), stage: early, transition: gathering)
            }
            #expect(pointed != pooled)
        }

        struct Pond: Story.Painting.Place {
            enum Turn: Hashable, Sendable {}

            var leaving: Story.Transition.Gather.Share?

            var body: Story.Painting.Scene { Dot(x: 500) }
        }

        static let west = Picture.Plane.Point<2>([480, 324])
        static let east = Picture.Plane.Point<2>([1440, 756])
        static let middle = Picture.Plane.Point<2>([960, 540])

        static let ponds = Story.Schedule<Story.Scene, Int>(
            Story.Screenplay<Story.Scene, Int>(tempo: Tempo.minute(60)) {
                Story.Act("ponds") {
                    Story.Beat("west", in: Pond(leaving: .init(0.25, 0.3))).theme(1)
                    Story.Beat("none", in: Pond()).theme(1)
                    Story.Beat("held", in: Pond(leaving: .init(0.25, 0.3))).theme(1)
                    Story.Beat("east", in: Pond(leaving: .init(0.75, 0.7))).continued().theme(1)
                    Story.Beat("last", in: Pond()).theme(1)
                }
            },
            starts: [0, 4, 8, 12, 16],
            lines: [],
            end: 20
        )

        static func stands(_ point: Picture.Plane.Point<2>, in beat: Ordinal, at age: Rational) throws -> Bool {
            let transition = Story.Transition.page.gathering()
            let cut = ponds.cut(.wide, over: .white, face: `Story.Film Tests`.face, subtitles: `Story.Film Tests`.style, at: middle)
            let rate = cut.format.rate
            let frame = rate.index(at: age)
            let start = try #require(ponds[beat]).lifetime.lowerBound
            let shown = try #require((rate.index(at: start) + frame).exactly(UInt.self))
            let picture = try withDependencies {
                $0.transition = transition
            } operation: {
                try cut.reel.picture(at: Ordinal(shown))
            }
            let stage = try #require(ponds.moment(beat, at: rate.start(of: frame))).stage
            let covered = try #require(stage.gathered(transition)).covered
            let mask = Story.Transition.Gather.pool(covered, around: point, on: .wide).mask()
            return picture.elements.contains { element in
                guard case .layer(let layer) = element else { return false }
                return layer.content.elements.last == mask
            }
        }

        @Test
        func `a scene after a drained one opens from the point that one left at`() throws {
            #expect(try Self.stands(Self.west, in: 1, at: 0.25))
            #expect(try Self.stands(Self.east, in: 4, at: 0.25))
        }

        @Test
        func `a scene closes at the point it leaves at, and a passage at that of its last scene`() throws {
            #expect(try Self.stands(Self.west, in: 0, at: 3.75))
            #expect(try Self.stands(Self.east, in: 3, at: 3.75))
        }

        @Test
        func `a scene with no point given opens and closes about its vignette's centre`() throws {
            #expect(try Self.stands(Self.middle, in: 0, at: 0.25))
            #expect(try Self.stands(Self.middle, in: 1, at: 3.75))
            #expect(try Self.stands(Self.middle, in: 2, at: 0.25))
        }

        @Test
        func `a reserve comes in before its start`() {
            #expect(Story.Stage(clock: .at(0), length: 10).reserve(from: 5) == 0)
            #expect(Story.Stage(clock: .at(6), length: 10).reserve(from: 5) == 0.9)
        }
    }
#endif
