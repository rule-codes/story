#if Watercolor
    import Dependencies
    import Easing
    import Story
    import Story_Watercolor
    import Picture
    import Rational
    import Picture_Drawing
    import Watercolor
    import Testing

    @Suite
    struct `Scenery Tests` {
        struct Disc: Watercolor.Painting {
            @Dependency(\.stage) var stage

            var x: Double

            func paint(on sheet: inout Watercolor.Sheet) {
                let centre = Picture.Plane.Point<2>([x + (stage.clock.seconds ?? 0), 500])
                sheet.wash(Picture.Plane.Ellipse.points(center: centre, rx: 40, ry: 40, count: 8), Picture.Color(hex: 0x336699), 0.5)
            }
        }

        struct Yard: Story.Painting.Place {
            enum Turn: Hashable, Sendable {
                case opens
            }

            @Dependency(\.moment) var moment

            var body: Story.Painting.Scene {
                let open = moment.eased(.glide, after: Turn.opens, over: 1)
                Watercolor.Group {
                    Story.Painting.Layer(depth: 0.3) {
                        Disc(x: 300)
                    }
                    .wet([Watercolor.Wet.Drop(Picture.Plane.Point<2>([300, 500]), rx: 200, ry: 200, start: 0.2, span: 1)], seed: 4)
                    .pen(0.5)
                    Story.Painting.Layer(depth: 1) {
                        Disc(x: 900 + 100 * open)
                        Disc(x: 1200).pen(1.5).wet([Watercolor.Wet.Drop(Picture.Plane.Point<2>([1200, 500]), rx: 80, ry: 80, start: 1, span: 1)])
                    }
                }
                .seed(7)
                .camera(Story.Camera.Rig(.wide)) { _ in Picture.Plane.Point<2>([960, 540]) }
            }
        }

        static func moment(_ seconds: Rational, opens: Rational = 2) -> Story.Moment {
            Story.Moment(stage: Story.Stage(clock: .at(seconds), length: 12), turns: [.init(Yard.Turn.opens, at: opens)])
        }

        @Test
        func `a place is a pure function of its frame: the same frame is the same picture`() throws {
            let yard = Yard()
            #expect(try yard.picture(Self.moment(3), on: .wide) == yard.picture(Self.moment(3), on: .wide))
            #expect(try yard.picture(Self.moment(3), on: .wide) != yard.picture(Self.moment(4), on: .wide))
            #expect(try yard.picture(Self.moment(3, opens: 2), on: .wide) != yard.picture(Self.moment(3, opens: 2.5), on: .wide))
        }

        @Test
        func `a body's modifiers set up its sheet and camera, the later one winning`() {
            let staged = Watercolor.Group { Disc(x: 1) }.seed(1).camera(Story.Camera.Rig(.portrait)).seed(2)
            #expect(staged.setup.seed == 2)
            #expect(staged.setup.rig == Story.Camera.Rig(.portrait))
            #expect(staged.setup.subject == nil)
        }

        @Test
        func `a place's body keeps the setup its modifiers gave, and the renderer uses it`() throws {
            struct Seeded: Story.Painting.Place {
                enum Turn: Hashable, Sendable {
                    case none
                }

                var seed: UInt64

                var body: Story.Painting.Scene {
                    Watercolor.Group {
                        Story.Painting.Layer(depth: 1) {
                            Watercolor.Strokes { sheet in
                                let line = [Picture.Plane.Point<2>([200, 500]), Picture.Plane.Point<2>([1700, 520])]
                                sheet.line(line, width: 3, gaps: 0.5)
                            }
                        }
                    }
                    .seed(seed)
                    .camera(Story.Camera.Rig(.wide)) { _ in Picture.Plane.Point<2>([960, 540]) }
                }
            }
            let setup = Seeded(seed: 5).body.setup
            #expect(Seeded(seed: 5).body.pen(0.5).wet(Watercolor.Wet.Wash([])).setup.seed == 5)
            #expect(Seeded(seed: 5).body.undrawn().pen(gap: 0.1).setup.seed == 5)
            #expect(setup.seed == 5)
            #expect(setup.subject != nil)
            let moment = Self.moment(3)
            #expect(try Seeded(seed: 5).picture(moment, on: .wide) != Seeded(seed: 6).picture(moment, on: .wide))
            #expect(try Seeded(seed: 5).picture(moment, on: .wide) == Seeded(seed: 5).picture(moment, on: .wide))
        }

        @Test
        func `the medium and the transition come from the frame's scope`() throws {
            let yard = Yard()
            let plain = try yard.picture(Self.moment(11.5), on: .wide)
            let calm = try withDependencies {
                $0.transition = .calm
            } operation: {
                Result { () throws(Typesetting.Error) -> Picture in try yard.picture(Self.moment(11.5), on: .wide) }
            }.get()
            #expect(plain != calm)
        }

        @Test
        func `an undrawn place paints its own body set down at once`() throws {
            struct Lined: Story.Painting.Place {
                typealias Turn = Yard.Turn

                var body: Story.Painting.Scene {
                    Watercolor.Group {
                        Story.Painting.Layer(depth: 1) {
                            Watercolor.Strokes { sheet in
                                let line = [Picture.Plane.Point<2>([200, 500]), Picture.Plane.Point<2>([1700, 520])]
                                sheet.line(line, width: 3, gaps: 0.5)
                            }
                        }
                    }
                    .seed(5)
                }
            }
            struct SetDown: Story.Painting.Place {
                typealias Turn = Yard.Turn

                var body: Story.Painting.Scene { Lined().body.undrawn() }
            }
            let early = Self.moment(0.2)
            #expect(try Lined().undrawn().picture(early, on: .wide) == SetDown().picture(early, on: .wide))
            // The pen has only begun the line; set down at once, it is all there.
            #expect(try Lined().undrawn().picture(early, on: .wide) != Lined().picture(early, on: .wide))
        }

        /// A yard that binds the medium and the transition to its own making, as a house of places does.
        struct Bound: Story.Painting.Place {
            typealias Turn = Yard.Turn

            var body: Story.Painting.Scene { Yard().body }

            func making(over: [Picture.Element]) -> Picture.Making {
                Picture.Making(of: self, over: over).binding {
                    $0.medium = Bound.medium
                    $0.transition = .calm
                }
            }

            static let medium = Watercolor.Medium(
                paper: Picture.Color(hex: 0xF0E0C0),
                ink: Picture.Color(hex: 0x203040),
                glow: [Picture.Color(hex: 0xFFC060)]
            )
        }

        @Test
        func `an undrawn place keeps what its place binds to its own making`() throws {
            let early = Self.moment(0.2)
            let bound = try Bound().undrawn().picture(early, on: .wide)
            let outer = try withDependencies {
                $0.medium = Bound.medium
                $0.transition = .calm
            } operation: {
                Result { () throws(Typesetting.Error) -> Picture in try Yard().undrawn().picture(early, on: .wide) }
            }.get()
            #expect(bound == outer)
            #expect(bound != (try Yard().undrawn().picture(early, on: .wide)))
        }

        @Test
        func `a titled place keeps its own picture and lays only the title over it`() throws {
            let title = Story.Title([.init("Yard", size: 120, baseline: 540)], .fadingIn(from: 0, over: 1))
            let titled = Yard().titled(title, ink: Picture.Color(hex: 0x203040))
            #expect(titled.title.lines.map(\.text) == ["Yard"])
            // No typeface is bound here, so the title lays no words and the picture is the place's own.
            #expect(try titled.picture(Self.moment(3), on: .wide) == Yard().picture(Self.moment(3), on: .wide))
        }
    }
#endif
