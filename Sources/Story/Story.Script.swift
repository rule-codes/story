extension Story {

    public protocol Script<Theme>: Sendable {
        associatedtype Theme: Hashable & Sendable

        var acts: [Story.Act<Story.Scene, Theme>] { get }
    }
}
