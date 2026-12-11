public import Picture
public import Vector

extension Story {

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

    public static let asMade = Self()

    public func point(_ point: Picture.Plane.Point<2>) -> Picture.Plane.Point<2> {
        Picture.Plane.Point<2>([scale * point[0] + offset.x, scale * point[1] + offset.y])
    }

    public var transform: Picture.Transform {
        Picture.Transform(rows: [[scale, 0, offset.x], [0, scale, offset.y]])
    }

    public var moved: Picture.Transform {
        Picture.Transform(rows: [[1, 0, offset.x], [0, 1, offset.y]])
    }
}
