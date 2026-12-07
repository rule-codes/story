public import Dependency

extension Story.Stage {

    /// The key of the stage a frame is drawn at.
    public enum Key {}
}

extension Story.Stage.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: Story.Stage { .still }
}
