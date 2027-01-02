#if Watercolor
    public import Dependency
    public import Rational
    public import Story
    public import Watercolor
    import Threefry

    extension Story.Painting {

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

        public func wet(_ wash: Watercolor.Wet.Wash) -> Story.Painting.Washed<Self> {
            Story.Painting.Washed(self, wash: wash)
        }

        public func wet(
            _ drops: [Watercolor.Wet.Drop],
            seed: UInt64 = 0,
            sink: Rational = .zero
        ) -> Story.Painting.Washed<Self> {
            wet(Watercolor.Wet.Wash(drops, seed: seed, sink: sink))
        }
    }

    extension Story.Painting.Layer {

        public func wet(_ drops: [Watercolor.Wet.Drop], seed: UInt64 = 0, sink: Rational = .zero) -> Self {
            wet(Watercolor.Wet.Wash(drops, seed: seed, sink: sink))
        }
    }

    extension Story.Painting.Washed: Swift.Sendable where Content: Swift.Sendable {}
#endif
