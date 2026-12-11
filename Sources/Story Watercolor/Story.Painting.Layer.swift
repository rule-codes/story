#if Watercolor
    public import Dependency
    public import Story
    public import Watercolor
    import Threefry

    extension Story.Painting {

        public struct Layer {
            public var depth: Double
            public var wash: Watercolor.Wet.Wash?
            public var stays: Bool
            public var content: Watercolor.Group

            @Dependency(\.stage) var stage
            @Dependency(\.camera) var camera
            @Dependency(\.format) var format
            @Dependency(\.transition) var transition

            public init(depth: Double, @Watercolor.Group.Builder _ content: () -> Watercolor.Group) {
                self.depth = depth
                self.wash = nil
                self.stays = false
                self.content = content()
            }
        }
    }

    extension Story.Painting.Layer: Watercolor.Painting {
        public func paint(on sheet: inout Watercolor.Sheet) {
            let wet = wash.map {
                stage.wet($0.drops, seed: Threefry.Key(seed: $0.seed), frameRate: format.rate, sink: $0.sink, transition, washes: stays ? .kept : .released)
            }
            sheet.timed(stage, camera, depth: depth, wet: wet, lasting: stays ? stage.staying(transition) : nil) { sheet in
                if stays, stage.held {
                    content.undrawn().paint(on: &sheet)
                } else {
                    content.paint(on: &sheet)
                }
            }
        }
    }

    extension Story.Painting.Layer {

        public func wet(_ wash: Watercolor.Wet.Wash) -> Self {
            var layer = self
            layer.wash = wash
            return layer
        }
    }

    extension Story.Painting.Layer {

        public func staying() -> Self {
            var layer = self
            layer.stays = true
            return layer
        }
    }
#endif
