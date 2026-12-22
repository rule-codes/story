#if Watercolor
    import Picture_Drawing
    import Picture_Dependency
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

        public var leaving: Story.Transition.Gather.Share? { points.leaving }

        public func events(on stage: Story.Stage) -> [Story.Event] { base.events(on: stage) }

        public func making(over: [Picture.Element]) -> Picture.Making {
            let points = points
            return base.making(over: over).binding {
                $0.gather.leaving = points.leaving
                $0.gather.arrival = points.arrival
            }
        }
    }

    extension Story.Painting.Place {

        public func gathering(
            to leaving: Story.Transition.Gather.Share? = nil,
            arrival: Story.Transition.Gather.Arrival = .drained
        ) -> Story.Painting.Gathered<Self> {
            Story.Painting.Gathered(self, points: .init(leaving: leaving, arrival: arrival))
        }
    }
#endif
