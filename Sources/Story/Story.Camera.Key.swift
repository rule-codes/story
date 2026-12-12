public import Dependency

extension Story.Camera {

    public enum Key {}
}

extension Story.Camera.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: Story.Camera { live }

    private static let live = Story.Camera(Story.Camera.Rig(.wide), push: 0, shots: [], at: 0)
}
