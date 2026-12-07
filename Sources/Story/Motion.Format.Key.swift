public import Dependency

extension Motion.Format {

    /// The key of the format a frame is drawn in.
    enum Key {}
}

extension Motion.Format.Key: Dependency::Dependency<Never>.Key {
    static var liveValue: Motion.Format { .wide }
}
