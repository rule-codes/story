public import Dependency

extension Story.Transition {

    public enum Key {}
}

extension Story.Transition.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: Story.Transition { .page }
}
