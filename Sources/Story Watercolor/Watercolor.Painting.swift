#if Watercolor
    public import Story
    public import Watercolor

    extension Watercolor.Painting {

        /// This painting on a sheet seeded with `seed`: its grain and the wobble of its lines.
        public func seed(_ seed: UInt64) -> Story.Painting.Scene {
            Story.Painting.Scene(self).seed(seed)
        }

        /// This painting seen through a camera set up as `rig`.
        public func camera(_ rig: Story.Camera.Rig) -> Story.Painting.Scene {
            Story.Painting.Scene(self).camera(rig)
        }

        /// This painting seen through a camera set up as `rig` that looks at `subject` for each framing.
        public func camera(
            _ rig: Story.Camera.Rig,
            subject: @escaping (Story.Framing.Cue) -> Picture.Plane.Point<2>
        ) -> Story.Painting.Scene {
            Story.Painting.Scene(self).camera(rig, subject: subject)
        }

        /// This painting seen through a camera that takes exactly `shots`, whatever the moment's framings.
        public func shots(_ shots: [Story.Camera.Shot]) -> Story.Painting.Scene {
            Story.Painting.Scene(self).shots(shots)
        }

        /// This painting drawn in with `pen`: the pause between its lines and its speed.
        public func drawn(with pen: Watercolor.Pen) -> Story.Painting.Scene {
            Story.Painting.Scene(self).drawn(with: pen)
        }

        /// This painting fading into the paper through `vignette`.
        public func vignette(_ vignette: Watercolor.Vignette) -> Story.Painting.Scene {
            Story.Painting.Scene(self).vignette(vignette)
        }
    }
#endif
