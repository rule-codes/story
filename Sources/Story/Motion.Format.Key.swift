public import Dependency

extension Motion.Format {

    enum Key {}
}

extension Motion.Format.Key: Dependency::Dependency<Never>.Key {
    static var liveValue: Motion.Format { .wide }
}
