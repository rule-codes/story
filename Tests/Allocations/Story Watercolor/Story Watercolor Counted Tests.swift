#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Picture
    import Rate
    import Rational
    import Story
    import Story_Watercolor
    import Testing
    import Threefry
    import Watercolor

    extension Allocations {
        @Test
        func `Story Watercolor calls whose result holds what they allocate`() {
            let scene = Story.Painting.Scene()
            let group = Watercolor.Group()
            let layer = Story.Painting.Layer(depth: 1) { group }
            let second: Rational = 1
            let entry = Watercolor.Pen.Entry()
            let pen = Watercolor.Pen.brisk
            Self.record("Picture.Making.init(staging:over:)", expected: 1) {
                Benchmark.consume(Picture.Making(staging: { Story.Painting.Scene() }))
            }
            Self.record("Story.Painting.Scene.pen(_: Rational)", expected: 2) { Benchmark.consume(scene.pen(second)) }
            Self.record("Story.Painting.Scene.pen(_: Watercolor.Pen.Entry)", expected: 2) { Benchmark.consume(scene.pen(entry)) }
            Self.record("Story.Painting.Scene.pen(gap:speed:)", expected: 2) { Benchmark.consume(scene.pen()) }
            Self.record("Story.Painting.Scene.undrawn()", expected: 2) { Benchmark.consume(scene.undrawn()) }
            Self.record("Watercolor.Painting.drawn(with:)", expected: 2) { Benchmark.consume(layer.drawn(with: pen)) }
            Self.record("Watercolor.Painting.seed(_:)", expected: 2) { Benchmark.consume(layer.seed(1)) }
        }

        // CEILING: The one allocation is the array the caller's variadic arguments are passed in.
        @Test
        func `Story Watercolor scene builder`() {
            let scene = Story.Painting.Scene()
            Self.record("Story.Painting.Scene.Builder.buildBlock(_:)", expected: 1) {
                Benchmark.consume(Story.Painting.Scene.Builder.buildBlock(scene))
            }
        }

        // CEILING: A scene made of a painting holds it as a part, so the array of parts and the painting boxed
        // for it are the result. A hashable painting is boxed once more for the value it is told apart by.
        @Test
        func `Story Watercolor scenes made of a painting hold it`() {
            let scene = Story.Painting.Scene()
            let layer = Story.Painting.Layer(depth: 1) { Watercolor.Group() }
            let point = Picture.Plane.Point<2>([0, 0])
            let glint = Watercolor.Glint(at: point, strength: 1, radius: 1, tint: .black)
            let drop = Watercolor.Wet.Drop(point, rx: 1, ry: 1, start: 1, span: 1)
            let wet = Watercolor.Wet([drop], seed: Threefry.Key(1, 1), clock: 1)
            let wash = Watercolor.Wet.Wash([drop])
            let rig = Story.Camera.Rig(centre: point, focus: point)
            let shots = [Story.Camera.Shot(at: 1, zoom: 1, subject: point)]
            let vignette = Watercolor.Vignette(center: point, rx: 1, ry: 1, seed: Threefry.Key(1, 1))
            Self.record("Story.Painting.Scene.init(_: some Watercolor.Painting)", expected: 2) {
                Benchmark.consume(Story.Painting.Scene(layer))
            }
            Self.record("Story.Painting.Scene.init(_: Painting)", expected: 3) { Benchmark.consume(Story.Painting.Scene(glint)) }
            Self.record("Story.Painting.Scene.Builder.buildExpression(_: some Watercolor.Painting)", expected: 2) {
                Benchmark.consume(Story.Painting.Scene.Builder.buildExpression(layer))
            }
            Self.record("Story.Painting.Scene.Builder.buildExpression(_: Painting)", expected: 3) {
                Benchmark.consume(Story.Painting.Scene.Builder.buildExpression(glint))
            }
            Self.record("Story.Painting.Scene.wet(_: Watercolor.Wet)", expected: 2) { Benchmark.consume(scene.wet(wet)) }
            Self.record("Story.Painting.Scene.wet(_: Watercolor.Wet.Wash)", expected: 2) { Benchmark.consume(scene.wet(wash)) }
            Self.record("Watercolor.Painting.camera(_:)", expected: 2) { Benchmark.consume(layer.camera(rig)) }
            Self.record("Watercolor.Painting.camera(_:subject:)", expected: 2) {
                Benchmark.consume(layer.camera(rig) { _ in Picture.Plane.Point<2>([0, 0]) })
            }
            Self.record("Watercolor.Painting.shots(_:)", expected: 2) { Benchmark.consume(layer.shots(shots)) }
            Self.record("Watercolor.Painting.vignette(_:)", expected: 2) { Benchmark.consume(layer.vignette(vignette)) }
        }

        // CEILING: The one allocation is the array of timed drops the wet holds.
        @Test
        func `Story stage times its drops into one array`() throws {
            let one: Rational = 1
            let rate = try Rate(one)
            let stage = Story.Stage.still
            let point = Picture.Plane.Point<2>([0, 0])
            let drops = [Watercolor.Wet.Drop(point, rx: 1, ry: 1, start: one, span: one)]
            let seed = Threefry.Key(1, 1)
            Self.record("Story.Stage.wet(_:seed:frameRate:sink:_:washes:)", expected: 1) {
                Benchmark.consume(stage.wet(drops, seed: seed, frameRate: rate))
            }
        }
    }
#endif
