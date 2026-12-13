public import Dependency
public import Picture

extension Story.Transition.Gather {

    public enum Lettering {}
}

extension Story.Transition.Gather.Lettering: Dependency::Dependency<Never>.Key {
    public static var liveValue: [Picture.Element] { [] }
}
