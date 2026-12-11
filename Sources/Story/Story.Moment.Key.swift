public import Dependency

extension Story.Moment {

    public enum Key {}
}

extension Story.Moment.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: Story.Moment { .still }
}
