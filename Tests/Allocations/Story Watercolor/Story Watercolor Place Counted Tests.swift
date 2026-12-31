#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Picture
    import Rational
    import Story
    import Story_Watercolor
    import Testing
    import Watercolor

    extension Allocations {
        private struct Pool: Story.Painting.Place {
            enum Turn: Hashable, Sendable {
                case ripples
            }

            var body: Story.Painting.Scene { Story.Painting.Scene() }
        }

        // CEILING: A making holds the closure that draws the place, and a titled or undrawn body holds its
        // scene.
        @Test
        func `Story Watercolor painted places answer for themselves`() {
            let pool = Pool()
            let stage = Story.Stage.still
            let title = Story.Title([], .fadingIn(from: 0, over: 1))
            let titled = Story.Painting.Titled(pool, title: title, ink: .black)
            let undrawn = Story.Painting.Undrawn(pool)
            Self.record("Story.Painting.Place.making(over:)", expected: 2) { Benchmark.consume(pool.making(over: [])) }
            Self.record("Picture.Making.init(of:over:)", expected: 2) { Benchmark.consume(Picture.Making(of: pool)) }
            Self.record("Story.Painting.Titled.init(_:title:ink:)", expected: 0) {
                Benchmark.consume(Story.Painting.Titled(pool, title: title, ink: .black))
            }
            Self.record("Story.Painting.Titled.body", expected: 1) { Benchmark.consume(titled.body) }
            Self.record("Story.Painting.Titled.way", expected: 0) { Benchmark.consume(titled.way) }
            Self.record("Story.Painting.Titled.events(on:)", expected: 0) { Benchmark.consume(titled.events(on: stage)) }
            Self.record("Story.Painting.Titled.making(over:)", expected: 3) { Benchmark.consume(titled.making(over: [])) }
            Self.record("Story.Painting.Place.titled(_:ink:)", expected: 0) { Benchmark.consume(pool.titled(title, ink: .black)) }
            Self.record("Story.Painting.Undrawn.init(_:)", expected: 0) { Benchmark.consume(Story.Painting.Undrawn(pool)) }
            Self.record("Story.Painting.Undrawn.body", expected: 3) { Benchmark.consume(undrawn.body) }
            Self.record("Story.Painting.Undrawn.way", expected: 0) { Benchmark.consume(undrawn.way) }
            Self.record("Story.Painting.Undrawn.events(on:)", expected: 0) { Benchmark.consume(undrawn.events(on: stage)) }
            Self.record("Story.Painting.Undrawn.making(over:)", expected: 3) { Benchmark.consume(undrawn.making(over: [])) }
            Self.record("Story.Painting.Place.undrawn()", expected: 0) { Benchmark.consume(pool.undrawn()) }
        }

        // CEILING: The washed painting and the layer are values that hold what they were given.
        @Test
        func `Story Watercolor paintings take a wash`() {
            let layer = Story.Painting.Layer(depth: 1) { Watercolor.Group() }
            let scene = Story.Painting.Scene()
            let drops = [Watercolor.Wet.Drop(Picture.Plane.Point<2>([0, 0]), rx: 1, ry: 1, start: 1, span: 1)]
            let wash = Watercolor.Wet.Wash(drops)
            Self.record("Watercolor.Painting.wet(_:)", expected: 0) {
                let washed: Story.Painting.Washed<Story.Painting.Scene> = scene.seed(1).wet(wash)
                Benchmark.consume(washed)
            }
            Self.record("Story.Painting.Layer.wet(_:seed:sink:)", expected: 0) { Benchmark.consume(layer.wet(drops)) }
        }
    }
#endif
