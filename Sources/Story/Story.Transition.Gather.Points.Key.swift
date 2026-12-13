public import Dependency

extension Story.Transition.Gather.Points {

    public enum Key {}
}

extension Story.Transition.Gather.Points.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: Story.Transition.Gather.Points { .init() }
}
