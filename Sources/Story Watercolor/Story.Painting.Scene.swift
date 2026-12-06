#if Watercolor
    public import Rational
    public import Story
    public import Watercolor

    extension Story.Painting {

        /// What a place's body declares: its paintings, in order, and the setup their modifiers gave. A body's
        /// builder keeps the setup, so `.seed(_:)` and `.camera(_:)` on a body reach the renderer.
        public struct Scene {
            public var content: Watercolor.Group
            public var setup: Story.Painting.Setup

            public init(_ content: Watercolor.Group = Watercolor.Group(), setup: Story.Painting.Setup = Story.Painting.Setup()) {
                self.content = content
                self.setup = setup
            }

            public init(_ painting: some Watercolor.Painting) {
                self.init(Watercolor.Group(painting))
            }

            public init<Painting: Watercolor.Painting & Hashable>(_ painting: Painting) {
                self.init(Watercolor.Group(painting))
            }
        }
    }

    extension Story.Painting.Scene: Watercolor.Painting {
        public func paint(on sheet: inout Watercolor.Sheet) {
            content.paint(on: &sheet)
        }
    }

    extension Story.Painting.Scene {

        /// This scene with `change` made to its setup.
        public func setting(_ change: (inout Story.Painting.Setup) -> Void) -> Self {
            var scene = self
            change(&scene.setup)
            return scene
        }

        public func seed(_ seed: UInt64) -> Self {
            setting { $0.seed = seed }
        }

        public func camera(_ rig: Story.Camera.Rig) -> Self {
            setting { $0.rig = rig }
        }

        public func camera(
            _ rig: Story.Camera.Rig,
            subject: @escaping (Story.Framing.Cue) -> Picture.Plane.Point<2>
        ) -> Self {
            setting {
                $0.rig = rig
                $0.subject = subject
            }
        }

        public func shots(_ shots: [Story.Camera.Shot]) -> Self {
            setting { $0.shots = shots }
        }

        public func drawn(with pen: Watercolor.Pen) -> Self {
            setting { $0.pen = pen }
        }

        public func vignette(_ vignette: Watercolor.Vignette) -> Self {
            setting { $0.vignette = vignette }
        }

        /// This scene laid on the frame as `lie` says: its paintings and the vignette it sets, both given as they
        /// were made.
        public func lying(_ lie: Story.Lie) -> Self {
            setting { $0.lie = lie }
        }

        /// This scene with its paintings started `seconds` into the pen's run, its setup kept.
        public func pen(_ seconds: Rational) -> Self {
            Self(Watercolor.Group(content.pen(seconds)), setup: setup)
        }

        /// This scene with its paintings started at `entry`, its setup kept.
        public func pen(_ entry: Watercolor.Pen.Entry) -> Self {
            Self(Watercolor.Group(content.pen(entry)), setup: setup)
        }

        /// This scene drawn with `gap` between its lines and at `speed`, its setup kept.
        public func pen(gap: Rational? = nil, speed: Double? = nil) -> Self {
            Self(Watercolor.Group(content.pen(gap: gap, speed: speed)), setup: setup)
        }

        /// This scene set down at once, not drawn in by the pen, its setup kept.
        public func undrawn() -> Self {
            Self(Watercolor.Group(content.undrawn()), setup: setup)
        }

        /// This scene with `wet` run into its paintings, its setup kept.
        public func wet(_ wet: Watercolor.Wet) -> Self {
            Self(Watercolor.Group(content.wet(wet)), setup: setup)
        }

        /// This scene with `wash` run into its paintings, its setup kept.
        public func wet(_ wash: Watercolor.Wet.Wash) -> Self {
            Self(Watercolor.Group(content.wet(wash)), setup: setup)
        }
    }
#endif
