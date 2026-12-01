#if Watercolor
    public import Story
    public import Watercolor

    extension Watercolor.Sheet {

        /// Runs `body` directly for stills or inside a depth-transformed plane for live stages.
        public mutating func timed(
            _ stage: Story.Stage,
            _ camera: Story.Camera,
            depth: Double,
            wet: Watercolor.Wet? = nil,
            _ body: (inout Self) -> Void
        ) {
            guard stage.isLive else { return body(&self) }
            plane(camera.transform(depth: depth), wet: wet, texture: camera.texture(depth: depth), body)
        }
    }
#endif
