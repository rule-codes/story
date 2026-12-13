#if Watercolor
    import Picture_Drawing
    public import Story

    extension Story.Painting {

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

        public func gathering(
            from coming: Story.Transition.Gather.Share? = nil,
            to leaving: Story.Transition.Gather.Share? = nil,
            arrival: Story.Transition.Gather.Arrival = .drained
        ) -> Story.Painting.Gathered<Self> {
            Story.Painting.Gathered(self, points: .init(coming: coming, leaving: leaving, arrival: arrival))
        }
    }
#endif
