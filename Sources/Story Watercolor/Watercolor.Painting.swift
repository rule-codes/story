#if Watercolor
    public import Story
    public import Watercolor

    extension Watercolor.Painting {

        public func seed(_ seed: UInt64) -> Story.Painting.Scene {
            Story.Painting.Scene(self).seed(seed)
        }

        public func camera(_ rig: Story.Camera.Rig) -> Story.Painting.Scene {
            Story.Painting.Scene(self).camera(rig)
        }

        public func camera(
            _ rig: Story.Camera.Rig,
            subject: @escaping (Story.Framing.Cue) -> Picture.Plane.Point<2>
        ) -> Story.Painting.Scene {
            Story.Painting.Scene(self).camera(rig, subject: subject)
        }

        public func shots(_ shots: [Story.Camera.Shot]) -> Story.Painting.Scene {
            Story.Painting.Scene(self).shots(shots)
        }

        public func drawn(with pen: Watercolor.Pen) -> Story.Painting.Scene {
            Story.Painting.Scene(self).drawn(with: pen)
        }

        public func vignette(_ vignette: Watercolor.Vignette) -> Story.Painting.Scene {
            Story.Painting.Scene(self).vignette(vignette)
        }
    }
#endif
