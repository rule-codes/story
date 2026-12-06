#if Watercolor
    import Picture_Drawing
    public import Story

    extension Story.Painting {

        /// A place with a title laid over it in `ink`: its painting is the place's own, and the title's words are written
        /// on the painting, under whatever is laid over the picture.
        public struct Titled<Base: Story.Painting.Place>: Story.Painting.Place {
            public var base: Base
            public var title: Story.Title
            public var ink: Picture.Color

            public init(_ base: Base, title: Story.Title, ink: Picture.Color) {
                self.base = base
                self.title = title
                self.ink = ink
            }
        }
    }

    extension Story.Painting.Titled {
        public typealias Turn = Base.Turn

        public var body: Story.Painting.Scene { base.body }

        public var way: Story.Transition.Way { base.way }

        public func events(on stage: Story.Stage) -> [Story.Event] { base.events(on: stage) }

        public func making(over: [Picture.Element]) -> Picture.Making {
            let title = title.elements(ink)
            return base.making(over: over).binding { $0.lettering = title + $0.lettering }
        }
    }

    extension Story.Painting.Place {

        /// This place with `title` laid over it in `ink`.
        public func titled(_ title: Story.Title, ink: Picture.Color) -> Story.Painting.Titled<Self> {
            Story.Painting.Titled(self, title: title, ink: ink)
        }
    }
#endif
