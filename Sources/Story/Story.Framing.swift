public import Picture

extension Story {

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

    public var subject: Picture.Plane.Point<2>? {
        if case .on(let point, _) = self { return point }
        return nil
    }
}
