#if Watercolor
    public import Story
    public import Watercolor

    extension Story.Painting {

        public struct Setup {
            public var seed: UInt64?
            public var rig: Story.Camera.Rig?
            public var subject: ((Story.Framing.Cue) -> Picture.Plane.Point<2>)?
            public var shots: [Story.Camera.Shot]?
            public var pen: Watercolor.Pen?
            public var vignette: Watercolor.Vignette?
            public var lie: Story.Lie?

            public init() {}
        }
    }

    extension Story.Painting.Setup {

        public func merging(_ other: Self) -> Self {
            var merged = self
            merged.seed = other.seed ?? seed
            merged.rig = other.rig ?? rig
            merged.subject = other.subject ?? subject
            merged.shots = other.shots ?? shots
            merged.pen = other.pen ?? pen
            merged.vignette = other.vignette ?? vignette
            merged.lie = other.lie ?? lie
            return merged
        }
    }
#endif
