#if Watercolor
    import Dependency
    import ISO_14496_22_Test_Support
    import Motion
    import Picture
    import Rational
    import Story
    import Story_Watercolor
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

        @Test
        func `a reserve comes in before its start`() {
            #expect(Story.Stage(clock: .at(0), length: 10).reserve(from: 5) == 0)
            #expect(Story.Stage(clock: .at(6), length: 10).reserve(from: 5) == 0.9)
        }
    }
#endif
