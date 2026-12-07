public import Dependency

extension Story.Moment {

    /// The key of the moment a frame draws.
    public enum Key {}
}

extension Story.Moment.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: Story.Moment { .still }
}
