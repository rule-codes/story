extension Story {

    /// Acts in order, as one script.
    public struct Acts<Theme: Hashable & Sendable>: Sendable {
        public var acts: [Story.Act<Story.Scene, Theme>]

        public init(_ acts: [Story.Act<Story.Scene, Theme>] = []) {
            self.acts = acts
        }
    }
}

extension Story.Acts: Story.Script {}
