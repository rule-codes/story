public import Dependency

extension Story.Transition {

    /// The key of how passages come onto the frame and leave it.
    public enum Key {}
}

extension Story.Transition.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: Story.Transition { .page }
}
