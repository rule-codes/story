public import Dependency

extension Story.Camera {

    /// The key of the camera a frame is seen through.
    public enum Key {}
}

extension Story.Camera.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: Story.Camera {
        Story.Camera(Story.Camera.Rig(.wide), push: 0, shots: [], at: 0)
    }
}
