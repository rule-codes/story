public import Picture
public import Rational

extension Story.Camera {

    public struct Shot: Sendable, Hashable {
        public var at: Rational
        public var zoom: Double
        public var subject: Picture.Plane.Point<2>
        public var span: Rational

        public init(at: Rational, zoom: Double, subject: Picture.Plane.Point<2>, span: Rational = Self.span) {
            self.at = at
            self.zoom = zoom
            self.subject = subject
            self.span = span
        }
    }
}

extension Story.Camera.Shot {
    public static let span: Rational = 1.2
}
