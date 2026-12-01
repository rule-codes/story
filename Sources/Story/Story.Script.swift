extension Story {

    /// What a film tells: acts of beats, each beat set in a place. An act is a script of itself, and a film's body
    /// is the script of its acts in order.
    public protocol Script<Theme>: Sendable {
        associatedtype Theme: Hashable & Sendable

        /// The script's acts, in order.
        var acts: [Story.Act<Story.Scene, Theme>] { get }
    }
}
