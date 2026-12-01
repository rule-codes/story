#if Watercolor
    public import Story
    public import Watercolor

    extension Story.Painting.Scene {

        /// Collects a place's body, keeping the setup its paintings carry: of two setups the later wins part by
        /// part.
        @resultBuilder
        public enum Builder {
            public static func buildExpression(_ scene: Story.Painting.Scene) -> Story.Painting.Scene {
                scene
            }

            public static func buildExpression(_ painting: some Watercolor.Painting) -> Story.Painting.Scene {
                Story.Painting.Scene(painting)
            }

            public static func buildExpression<Painting: Watercolor.Painting & Hashable>(_ painting: Painting) -> Story.Painting.Scene {
                Story.Painting.Scene(painting)
            }

            public static func buildBlock(_ scenes: Story.Painting.Scene...) -> Story.Painting.Scene {
                buildArray(scenes)
            }

            public static func buildOptional(_ scene: Story.Painting.Scene?) -> Story.Painting.Scene {
                scene ?? Story.Painting.Scene()
            }

            public static func buildEither(first scene: Story.Painting.Scene) -> Story.Painting.Scene {
                scene
            }

            public static func buildEither(second scene: Story.Painting.Scene) -> Story.Painting.Scene {
                scene
            }

            public static func buildArray(_ scenes: [Story.Painting.Scene]) -> Story.Painting.Scene {
                Story.Painting.Scene(
                    Watercolor.Group(scenes.flatMap(\.content.parts)),
                    setup: scenes.reduce(Story.Painting.Setup()) { $0.merging($1.setup) }
                )
            }
        }
    }
#endif
