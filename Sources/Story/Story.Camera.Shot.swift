public import Picture
public import Rational

extension Story.Camera {

    /// A timed camera framing keyframe targeting `subject` at magnification `zoom`.
    public struct Shot: Sendable, Hashable {
        public var at: Rational
        public var zoom: Double
        public var subject: Picture.Plane.Point<2>
        public var span: Rational

        public init(at: Rational, zoom: Double, subject: Picture.Plane.Point<2>, span: Rational = 1.2) {
            self.at = at
            self.zoom = zoom
            self.subject = subject
            self.span = span
        }
    }
}
