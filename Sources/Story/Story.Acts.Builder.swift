extension Story.Acts {

    @resultBuilder
    public enum Builder {
        public static func buildExpression(_ act: Story.Act<Story.Scene, Theme>) -> Story.Acts<Theme> {
            Story.Acts([act])
        }

        public static func buildExpression(_ script: some Story.Script<Theme>) -> Story.Acts<Theme> {
            Story.Acts(script.acts)
        }

        public static func buildBlock(_ parts: Story.Acts<Theme>...) -> Story.Acts<Theme> {
            Story.Acts(parts.flatMap(\.acts))
        }

        public static func buildOptional(_ part: Story.Acts<Theme>?) -> Story.Acts<Theme> {
            part ?? Story.Acts()
        }

        public static func buildEither(first part: Story.Acts<Theme>) -> Story.Acts<Theme> {
            part
        }

        public static func buildEither(second part: Story.Acts<Theme>) -> Story.Acts<Theme> {
            part
        }

        public static func buildArray(_ parts: [Story.Acts<Theme>]) -> Story.Acts<Theme> {
            var acts: [Story.Act<Story.Scene, Theme>] = []
            acts.reserveCapacity(parts.reduce(0) { $0 + $1.acts.count })
            for part in parts { acts.append(contentsOf: part.acts) }
            return Story.Acts(acts)
        }
    }
}
