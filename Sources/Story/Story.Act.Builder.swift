extension Story.Act {

    @resultBuilder
    public enum Builder {
        public static func buildExpression(_ act: Story.Act<Scene, Theme>) -> [Story.Act<Scene, Theme>] {
            [act]
        }

        public static func buildBlock(_ acts: [Story.Act<Scene, Theme>]...) -> [Story.Act<Scene, Theme>] {
            acts.flatMap { $0 }
        }

        public static func buildOptional(_ acts: [Story.Act<Scene, Theme>]?) -> [Story.Act<Scene, Theme>] {
            acts ?? []
        }

        public static func buildEither(first acts: [Story.Act<Scene, Theme>]) -> [Story.Act<Scene, Theme>] {
            acts
        }

        public static func buildEither(second acts: [Story.Act<Scene, Theme>]) -> [Story.Act<Scene, Theme>] {
            acts
        }

        public static func buildArray(_ acts: [[Story.Act<Scene, Theme>]]) -> [Story.Act<Scene, Theme>] {
            var joined: [Story.Act<Scene, Theme>] = []
            joined.reserveCapacity(acts.reduce(0) { $0 + $1.count })
            for part in acts { joined.append(contentsOf: part) }
            return joined
        }
    }
}
