#if Watercolor
    public import Dependencies
    public import Story
    public import Watercolor
    import Threefry

    extension Story.Painting {

        /// A plane of the camera: the paintings at one depth, moved, pushed and zoomed together. It reads the frame's
        /// stage and camera from the dependencies in scope. A layer run in wet soaks in its own plane, so its drops
        /// are in the painting's coordinates.
        public struct Layer {
            public var depth: Double
            public var wash: Watercolor.Wet.Wash?
            public var content: Watercolor.Group

            @Dependency(\.stage) var stage
            @Dependency(\.camera) var camera
            @Dependency(\.format) var format
            @Dependency(\.transition) var transition

            public init(depth: Double, @Watercolor.Group.Builder _ content: () -> Watercolor.Group) {
                self.depth = depth
                self.wash = nil
                self.content = content()
            }
        }
    }

    extension Story.Painting.Layer: Watercolor.Painting {
        public func paint(on sheet: inout Watercolor.Sheet) {
            let wet = wash.map {
                stage.wet($0.drops, seed: Threefry.Key(seed: $0.seed), frameRate: format.rate, sink: $0.sink, transition)
            }
            sheet.timed(stage, camera, depth: depth, wet: wet) { sheet in
                content.paint(on: &sheet)
            }
        }
    }

    extension Story.Painting.Layer {

        /// This layer run in `wash`, in its own plane.
        public func wet(_ wash: Watercolor.Wet.Wash) -> Self {
            var layer = self
            layer.wash = wash
            return layer
        }
    }
#endif
