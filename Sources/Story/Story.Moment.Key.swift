public import Dependency

extension Story.Moment {

    /// The key of the moment a frame draws.
    public enum Key {}
}

extension Story.Moment.Key: Dependency::__Dependency.Key {
    public static var liveValue: Story.Moment { .still }
}
