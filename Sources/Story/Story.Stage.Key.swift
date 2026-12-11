public import Dependency

extension Story.Stage {

    public enum Key {}
}

extension Story.Stage.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: Story.Stage { .still }
}
