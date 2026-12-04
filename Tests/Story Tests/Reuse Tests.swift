#if Watercolor
    import Dependencies
    import Easing
    import Story
    import Story_Watercolor
    import Picture
    import Rational
    import Watercolor
    import Testing
    import Threefry

    @Suite
    struct `Reuse Tests` {
        /// Reads the clock through its sheet: painted anew whenever the clock moves.
        struct Mover: Watercolor.Painting, Hashable {
            var x: Double

            func paint(on sheet: inout Watercolor.Sheet) {
                let centre = Picture.Plane.Point<2>([x + 10 * (sheet.stage.seconds ?? 0), 500])
                sheet.wash(Picture.Plane.Ellipse.points(center: centre, rx: 40, ry: 40, count: 8), Picture.Color(hex: 0x336699), 0.5)
                sheet.line([centre, Picture.Plane.Point<2>([x, 700])])
            }
        }

        /// Asks the stage for an easing: settled once the easing has ended.
        struct Riser: Watercolor.Painting, Hashable {
            var x: Double

            func paint(on sheet: inout Watercolor.Sheet) {
                let risen = sheet.stage.eased(.glide, from: 1, over: 1)
                let centre = Picture.Plane.Point<2>([x, 600 - 200 * risen])
                sheet.wash(Picture.Plane.Ellipse.points(center: centre, rx: 30, ry: 50, count: 8), Picture.Color(hex: 0x996633), 0.6, on: .front)
                if sheet.stage.isLive { sheet.dot(centre, 3) }
            }
        }

        /// Asks nothing but the pen.
        struct Fence: Watercolor.Painting, Hashable {
            var posts: Int

            func paint(on sheet: inout Watercolor.Sheet) {
                (0..<posts).forEach { post in
                    let x = 200 + 60 * Double(post)
                    sheet.line([Picture.Plane.Point<2>([x, 800]), Picture.Plane.Point<2>([x + 4, 700])])
                }
                sheet.hatch(Picture.Plane.Point<2>([200, 820]), Picture.Plane.Point<2>([800, 820]), count: 6, spread: .init(x: 3, y: 3), length: 12, angle: 1)
            }
        }

        struct Yard: Story.Painting.Place {
            enum Turn: Hashable, Sendable {
                case none
            }

            var body: Story.Painting.Scene {
                Watercolor.Group {
                    Story.Painting.Layer(depth: 0.4) {
                        Fence(posts: 5)
                        Riser(x: 400)
                    }
                    .wet([Watercolor.Wet.Drop(Picture.Plane.Point<2>([400, 600]), rx: 300, ry: 300, start: 0.2, span: 1)], seed: 4)
                    Story.Painting.Layer(depth: 1) {
                        Mover(x: 900)
                        Fence(posts: 3).pen(0.8)
                        Riser(x: 1200).undrawn()
                        Mover(x: 1300).wet([Watercolor.Wet.Drop(Picture.Plane.Point<2>([1300, 500]), rx: 80, ry: 80, start: 1, span: 1)])
                    }
                }
                .seed(11)
                .camera(Story.Camera.Rig(.wide)) { _ in Picture.Plane.Point<2>([960, 540]) }
            }
        }

        static func picture(_ seconds: Rational?, keeping kept: Picture.Kept) throws -> Picture {
            let stage = Story.Stage(clock: seconds.map { .at($0) } ?? .still, length: 12)
            return try Yard().making(Story.Moment(stage: stage), on: .wide).picture(kept)
        }

        static func picture(_ seconds: Rational?) throws -> Picture {
            try picture(seconds, keeping: Picture.Kept())
        }

        @Test(arguments: [nil, 0, 0.25, 0.9, 1.5, 1.99, 2, 2.5, 6, 11.5, 11.9] as [Rational?])
        func `a place that reuses its paintings draws the picture a place that paints them all draws`(seconds: Rational?) throws {
            let kept = Picture.Kept()
            for earlier: Rational in [5.0, 0.3, 1.5, 3, 11.6] {
                _ = try Self.picture(earlier, keeping: kept)
            }
            #expect(try Self.picture(seconds, keeping: kept) == Self.picture(seconds))
            #expect(try Self.picture(seconds, keeping: kept) == Self.picture(seconds))
        }

        @Test
        func `a wash has begun on its passage's first frame, by a frame and no more, and is dry as early as ever`() throws {
            let drop = Watercolor.Wet.Drop(Picture.Plane.Point<2>([0, 0]), rx: 10, ry: 10, start: 0.2, span: 1.6)
            func wet(_ seconds: Rational) -> Watercolor.Wet {
                Story.Stage(clock: .at(seconds), length: 12).wet([drop], seed: Threefry.Key(seed: 1), frameRate: Motion.Format.wide.rate)
            }
            #expect(!wet(0).untouched)
            #expect(wet(0).drops.first?.start == -Story.Transition.fallen)
            #expect(wet(0).spread(wet(0).drops[0]) < 0.05)
            #expect(wet(1.21).dry)
            #expect(!wet(1.1).dry)
        }

        @Test
        func `a wash drains with the ink, and a trace of it is there on the last frame`() throws {
            let drops = (0..<3).map { _ in Watercolor.Wet.Drop(Picture.Plane.Point<2>([0, 0]), rx: 10, ry: 10, start: 0.2, span: 1) }
            let rate = Motion.Format.wide.rate
            for transition in [Story.Transition.page, .calm] {
                let wet = Story.Stage(clock: .at(6), length: 12).wet(drops, seed: Threefry.Key(seed: 1), frameRate: rate, transition)
                #expect(wet.drops.first?.sink == 12 - transition.fade)
                for drop in wet.drops {
                    let sink = try #require(drop.sink)
                    #expect(sink >= 12 - transition.fade)
                    #expect(sink + drop.drain == 12 + Story.Transition.gone)
                }
                let last = Story.Stage(clock: .at(12 - rate.period), length: 12).wet(drops, seed: Threefry.Key(seed: 1), frameRate: rate, transition)
                #expect(!last.untouched)
                #expect(last.drops.allSatisfy { last.radius($0) < 0.2 * Watercolor.Wet.held })
            }
        }

        @Test
        func `the washes of a layer that stays do not sink, and none sink in a passage that is washed over`() throws {
            let drops = [Watercolor.Wet.Drop(Picture.Plane.Point<2>([0, 0]), rx: 10, ry: 10, start: 0.2, span: 1)]
            let rate = Motion.Format.wide.rate
            let key = Threefry.Key(seed: 1)
            func stage(_ exit: Story.Transition.Way) -> Story.Stage { Story.Stage(clock: .at(11.9), length: 12, exit: exit) }
            for way in Story.Transition.Way.allCases {
                #expect(stage(way).wet(drops, seed: key, frameRate: rate, .calm, washes: .kept).dry)
                #expect(stage(way).wet(drops, seed: key, frameRate: rate, .calm).dry == way.whole)
                #expect(stage(way).sinks() == !way.whole)
                #expect(!stage(way).sinks(washes: .kept))
            }
            #expect(!Story.Stage(clock: .at(5), length: nil).sinks())
        }

        @Test
        func `what is held is there on the first frame, and so is every early wash of a passage washed in`() throws {
            let early = Watercolor.Wet.Drop(Picture.Plane.Point<2>([0, 0]), rx: 10, ry: 10, start: 0.9, span: 1)
            let late = Watercolor.Wet.Drop(Picture.Plane.Point<2>([0, 0]), rx: 10, ry: 10, start: 3.1, span: 1)
            let rate = Motion.Format.wide.rate
            let key = Threefry.Key(seed: 1)
            func stage(_ entry: Story.Transition.Way) -> Story.Stage { Story.Stage(clock: .at(0), length: 12, entry: entry) }
            #expect(stage(.drains).wet([early], seed: key, frameRate: rate, .calm, washes: .kept).untouched)
            #expect(stage(.holds).wet([early], seed: key, frameRate: rate, .calm, washes: .kept).dry)
            #expect(stage(.holds).wet([early], seed: key, frameRate: rate, .calm).untouched)
            #expect(stage(.washes).wet([early], seed: key, frameRate: rate, .calm).dry)
            #expect(stage(.washes).wet([late], seed: key, frameRate: rate, .calm).untouched)
            #expect(stage(.holds).held && !stage(.drains).held && !Story.Stage.still.held)
        }

        @Test
        func `a later frame of a place finds the paintings the frames before it kept`() throws {
            let kept = Picture.Kept()
            _ = try Self.picture(6, keeping: kept)
            let nodes = kept.value { Watercolor.Nodes() }
            let before = nodes.counted
            _ = try Self.picture(7, keeping: kept)
            #expect(before.made > 0)
            #expect(nodes.counted.found > before.found)
        }
    }
#endif
