extension Story.Line {

    @resultBuilder
    public enum Builder {
        public static func buildExpression(_ line: Story.Line<Turn>) -> [Story.Line<Turn>] {
            [line]
        }

        public static func buildBlock(_ lines: [Story.Line<Turn>]...) -> [Story.Line<Turn>] {
            lines.flatMap { $0 }
        }

        public static func buildOptional(_ lines: [Story.Line<Turn>]?) -> [Story.Line<Turn>] {
            lines ?? []
        }

        public static func buildEither(first lines: [Story.Line<Turn>]) -> [Story.Line<Turn>] {
            lines
        }

        public static func buildEither(second lines: [Story.Line<Turn>]) -> [Story.Line<Turn>] {
            lines
        }

        public static func buildArray(_ lines: [[Story.Line<Turn>]]) -> [Story.Line<Turn>] {
            lines.dropFirst().reduce(into: lines.first ?? []) { $0 += $1 }
        }
    }
}
