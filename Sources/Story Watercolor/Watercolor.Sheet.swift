#if Watercolor
    public import Story
    public import Watercolor

    extension Watercolor.Sheet {

        public mutating func timed(
            _ stage: Story.Stage,
            _ camera: Story.Camera,
            depth: Double,
            wet: Watercolor.Wet? = nil,
            lasting: Double? = nil,
            _ body: (inout Self) -> Void
        ) {
            guard stage.isLive else { return body(&self) }
            plane(camera.transform(depth: depth), wet: wet, texture: camera.texture(depth: depth), lasting: lasting, body)
        }
    }
#endif
