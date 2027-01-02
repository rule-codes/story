#if Watercolor
    import Dependency
    public import Story

    extension Story.Painting {

        public struct Undrawn<Base: Story.Painting.Place>: Story.Painting.Place {
            public var base: Base

            public init(_ base: Base) {
                self.base = base
            }
        }
    }

    extension Story.Painting.Undrawn {
        public typealias Turn = Base.Turn

        public var body: Story.Painting.Scene { base.body.undrawn() }

        public var way: Story.Transition.Way { base.way }

        public func events(on stage: Story.Stage) -> [Story.Event] { base.events(on: stage) }

        public func making(over: [Picture.Element]) -> Picture.Making {
            let making = base.making(over: over)
            return Picture.Making { kept throws(Typesetting.Error) in
                try Story.drawn(with: { $0.setDown = true }, drawing: { () throws(Typesetting.Error) in try making.picture(kept) })
            }
        }
    }

    extension Story.Painting.Place {

        public func undrawn() -> Story.Painting.Undrawn<Self> {
            Story.Painting.Undrawn(self)
        }
    }

    extension Story.Painting.Undrawn: Swift.Equatable where Base: Swift.Equatable {}
    extension Story.Painting.Undrawn: Swift.Hashable where Base: Swift.Hashable {}
#endif
