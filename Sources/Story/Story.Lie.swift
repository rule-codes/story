public import Picture
public import Vector

extension Story {

    /// How a painting made for a sheet of one shape lies on a frame of another: `scale` times its size and moved by
    /// `offset`, so that a point of the painting is at `scale` times itself plus `offset` on the frame.
    public struct Lie: Sendable, Hashable {
        public var scale: Double
        public var offset: Vector<2, Double>

        public init(scale: Double = 1, offset: Vector<2, Double> = Vector<2, Double>(x: 0, y: 0)) {
            self.scale = scale
            self.offset = offset
        }
    }
}

extension Story.Lie {

    /// A painting on the frame as it was made.
    public static let asMade = Self()

    /// Where `point` of the painting is on the frame.
    public func point(_ point: Picture.Plane.Point<2>) -> Picture.Plane.Point<2> {
        Picture.Plane.Point<2>([scale * point[0] + offset.x, scale * point[1] + offset.y])
    }

    /// The transform that lays the painting on the frame.
    public var transform: Picture.Transform {
        Picture.Transform(rows: [[scale, 0, offset.x], [0, scale, offset.y]])
    }

    /// The transform that moves what is already drawn at this lie's scale to its place on the frame.
    public var moved: Picture.Transform {
        Picture.Transform(rows: [[1, 0, offset.x], [0, 1, offset.y]])
    }
}
