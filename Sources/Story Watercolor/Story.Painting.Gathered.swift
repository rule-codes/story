#if Watercolor
    import Picture_Drawing
    public import Story

    extension Story.Painting {

        /// A place whose painting gathers at given points of the frame: its painting is the place's own.
        public struct Gathered<Base: Story.Painting.Place>: Story.Painting.Place {
            public var base: Base
            public var points: Story.Transition.Gather.Points

            public init(_ base: Base, points: Story.Transition.Gather.Points) {
                self.base = base
                self.points = points
            }
        }
    }

    extension Story.Painting.Gathered {
        public typealias Turn = Base.Turn

        public var body: Story.Painting.Scene { base.body }

        public var way: Story.Transition.Way { base.way }

        public func events(on stage: Story.Stage) -> [Story.Event] { base.events(on: stage) }

        public func making(over: [Picture.Element]) -> Picture.Making {
            let points = points
            return base.making(over: over).binding { $0.gather = points }
        }
    }

    extension Story.Painting.Place {

        /// This place with its painting spreading from `coming` as it comes and contracting to `leaving` as it
        /// leaves, each a point of the frame; `standing`, it covers the page from its first frame.
        public func gathering(from coming: Story.Transition.Gather.Share? = nil, to leaving: Story.Transition.Gather.Share? = nil, standing: Bool = false) -> Story.Painting.Gathered<Self> {
            Story.Painting.Gathered(self, points: .init(coming: coming, leaving: leaving, standing: standing))
        }
    }
#endif
