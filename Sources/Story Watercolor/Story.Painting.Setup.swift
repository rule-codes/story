#if Watercolor
    public import Story
    public import Watercolor

    extension Story.Painting {

        /// How a place's sheet and camera are set up before its body is painted. Every part is optional: what a
        /// body does not set falls to the frame's format.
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

        /// This setup with every part `other` sets taken from it.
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
