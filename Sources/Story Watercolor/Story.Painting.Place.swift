#if Watercolor
    import Dependencies
    import Easing
    public import Rational
    public import Story
    import Watercolor
    import Threefry

    extension Story.Painting {

        /// A story's place painted in watercolour: its `body` declares the paintings of the frame in scope, usually
        /// ``Story/Painting/Layer``s from the farthest to the nearest. The body's own modifiers set the sheet's seed and
        /// the camera; everything else follows from the frame's inputs.
        public protocol Place: Story.Place {
            @Story.Painting.Scene.Builder var body: Story.Painting.Scene { get }
        }
    }

    extension Story.Painting.Place {
        public func making(over: [Picture.Element]) -> Picture.Making {
            Picture.Making(of: self, over: over)
        }
    }

    extension Picture.Making {

        /// How the picture of `place` at the frame in scope is made.
        public init<Place: Story.Painting.Place>(of place: Place, over: [Picture.Element] = []) {
            self.init(staging: { place.body }, over: over)
        }

        /// How the picture of the frame in scope is made from the painting `staging` gives, read when the picture
        /// is made, and set down at once inside an undrawn place's making, and in a passage that is washed in or
        /// whose painting gathers: the wash or the pool uncovers a painting that is there, lines and all.
        public init(staging painting: @escaping @Sendable () -> Story.Painting.Scene, over: [Picture.Element] = []) {
            self.init { kept in
                @Dependency(\.setDown) var setDown
                @Dependency(\.stage) var stage
                @Dependency(\.transition) var transition
                let scene = painting()
                return Picture(staging: setDown || stage.washed || stage.spreads(transition) ? scene.undrawn() : scene, over: over, keeping: kept)
            }
        }
    }

    extension Picture {

        /// The picture of the frame in scope: `painting` on a sheet of the frame's format and medium, seen through
        /// the camera its setup and the moment's framings give, turned in and out by the frame's transition.
        init(staging painting: Story.Painting.Scene, over: [Picture.Element], keeping kept: Picture.Kept) {
            @Dependency(\.stage) var stage
            @Dependency(\.moment) var moment
            @Dependency(\.format) var format
            @Dependency(\.transition) var transition
            @Dependency(\.medium) var medium
            @Dependency(\.gather) var gather
            let setup = painting.setup
            let size = (width: format.size.width.underlying, height: format.size.height.underlying)
            let rig = setup.rig ?? Story.Camera.Rig(format)
            let shots = setup.shots ?? moment.shots { setup.subject?($0) ?? rig.centre }
            var camera = Story.Camera(rig, push: stage.push, shots: shots, at: stage.clock.instant ?? .zero)
            camera.held = shots.first?.zoom ?? 1
            let lie = setup.lie ?? .asMade
            camera.lie = lie
            var sheet = Watercolor.Sheet(
                seed: Threefry.Key(seed: setup.seed ?? 0),
                paper: Watercolor.Paper(width: size.width, height: size.height, medium: medium),
                nodes: kept.value { Watercolor.Nodes() }
            )
            var pen = setup.pen ?? Watercolor.Pen()
            if setup.pen == nil { pen.gap = 0.03 }
            pen.clock = stage.clock.instant
            sheet.pen = pen
            withDependencies {
                $0.camera = camera
            } operation: {
                painting.paint(on: &sheet)
            }
            let vignette =
                setup.vignette.map { Watercolor.Vignette(center: lie.point($0.center), rx: lie.scale * $0.rx, ry: lie.scale * $0.ry, seed: $0.seed) }
                ?? Watercolor.Vignette(
                    center: format.point(at: Scale([0.5, 0.5])),
                    rx: size.width * 0.427,
                    ry: size.height * 0.435,
                    seed: Threefry.Key(seed: 12)
                )
            @Dependency(\.lettering) var lettering
            guard let gathered = stage.gathered(transition, standing: gather.standing) else {
                self.init(sheet, vignette: vignette, ink: stage.ink(transition), placed: stage.placed(width: size.width, transition), over: lettering + over)
                return
            }
            // The painting gathers: it is cut to its pool over bare paper, and what is written on it with it. What
            // is laid over the picture lies over both, whole.
            let bare = Watercolor.Sheet(seed: Threefry.Key(seed: setup.seed ?? 0), paper: sheet.paper, nodes: sheet.nodes)
            self = Story.Transition.Gather.picture(
                of: Picture(sheet, vignette: vignette, ink: stage.ink(transition), placed: stage.placed(width: size.width, transition)),
                on: Picture(bare, vignette: vignette),
                at: gathered.covered,
                around: (gathered.leaving ? gather.leaving : gather.coming).map { format.point(at: Scale([$0.across, $0.down])) } ?? vignette.center,
                on: format,
                lettering: lettering,
                words: over
            )
        }
    }

    extension Story.Stage {

        /// How much paper is kept white under a figure whose layer runs in from `start`: none until its wash has
        /// arrived, then most of it, fading with the ink under `transition`.
        public func reserve(from start: Rational, _ transition: Story.Transition = .page) -> Double {
            0.9 * eased(Easing<Double>.settle, from: start - Self.lead + 0.25, over: 0.6) * ink(transition)
        }
    }
#endif
