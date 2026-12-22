#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Picture
    import Rational
    import Story
    import Story_Watercolor
    import Testing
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
    }
#endif
