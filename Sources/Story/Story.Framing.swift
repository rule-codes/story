public import Picture

extension Story {

    /// How the camera frames a line: a named zoom on the subject its place gives it, `held` to keep the framing it
    /// has, or `on` a point of the picture at a zoom of the script's own.
    public enum Framing: Sendable, Hashable {
        case wide
        case near
        case close
        case detail
        case held
        case on(Picture.Plane.Point<2>, zoom: Double)
    }
}

extension Story.Framing {

    /// The camera's zoom for this framing, or `nil` when the framing is held.
    public var zoom: Double? {
        switch self {
        case .wide: 1.0
        case .near: 1.3
        case .close: 1.6
        case .detail: 2.2
        case .held: nil
        case .on(_, let zoom): zoom
        }
    }
}

extension Story.Framing {

    /// The point the script itself frames, where it names one.
    public var subject: Picture.Plane.Point<2>? {
        if case .on(let point, _) = self { return point }
        return nil
    }
}
