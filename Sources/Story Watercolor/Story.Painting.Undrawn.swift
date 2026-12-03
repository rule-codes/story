#if Watercolor
    import Dependencies
    public import Story

    extension Story.Painting {

        /// A place set down at once, never drawn in by the pen: its painting is the place's own, undrawn, and its
        /// making is the place's own too, so what the place binds to its making (a house's paper and ink) holds.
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
                try withDependencies {
                    $0.setDown = true
                } operation: {
                    Result { () throws(Typesetting.Error) -> Picture in try making.picture(kept) }
                }.get()
            }
        }
    }

    extension Story.Painting.Place {

        /// This place set down at once, never drawn in by the pen.
        public func undrawn() -> Story.Painting.Undrawn<Self> {
            Story.Painting.Undrawn(self)
        }
    }
#endif
