#if Watercolor
    public import Dependencies
    public import Rational
    public import Story
    public import Watercolor
    import Threefry

    extension Story.Painting {

        /// A painting run in a wash at the frame's stage: wet where the stage's clock has let the drops spread, sunk
        /// back as the passage ends, whole for a still.
        public struct Washed<Content: Watercolor.Painting> {
            public var content: Content
            public var wash: Watercolor.Wet.Wash

            @Dependency(\.stage) var stage
            @Dependency(\.format) var format
            @Dependency(\.transition) var transition

            public init(_ content: Content, wash: Watercolor.Wet.Wash) {
                self.content = content
                self.wash = wash
            }
        }
    }

    extension Story.Painting.Washed: Watercolor.Painting {
        public func paint(on sheet: inout Watercolor.Sheet) {
            guard stage.isLive else { return sheet.paint(inner: content) }
            let wet = stage.wet(wash.drops, seed: Threefry.Key(seed: wash.seed), frameRate: format.rate, sink: wash.sink, transition)
            content.wet(wet).paint(on: &sheet)
        }
    }

    extension Watercolor.Painting {

        /// This painting run in `wash` at the frame's stage.
        public func wet(_ wash: Watercolor.Wet.Wash) -> Story.Painting.Washed<Self> {
            Story.Painting.Washed(self, wash: wash)
        }

        /// This painting run in a wash of `drops`.
        public func wet(
            _ drops: [Watercolor.Wet.Drop],
            seed: UInt64 = 0,
            sink: Rational = .zero
        ) -> Story.Painting.Washed<Self> {
            wet(Watercolor.Wet.Wash(drops, seed: seed, sink: sink))
        }
    }

    extension Story.Painting.Layer {

        /// This layer run in a wash of `drops`, in its own plane.
        public func wet(_ drops: [Watercolor.Wet.Drop], seed: UInt64 = 0, sink: Rational = .zero) -> Self {
            wet(Watercolor.Wet.Wash(drops, seed: seed, sink: sink))
        }
    }
#endif
