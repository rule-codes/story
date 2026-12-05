public import Picture
public import Rational
public import Vector

extension Story.Camera {

    /// How a camera is set up for a place, before any shot moves it: where the frame's centre and the push's
    /// focus are, how much nearer planes come closer, and how far they drift.
    public struct Rig: Sendable, Hashable {
        public var centre: Picture.Plane.Point<2>
        public var focus: Picture.Plane.Point<2>
        public var closer: Double
        public var drift: Vector<2, Double>
        public var centred: Bool

        public init(
            centre: Picture.Plane.Point<2>,
            focus: Picture.Plane.Point<2>,
            closer: Double = 0.075,
            drift: Vector<2, Double> = Vector<2, Double>(x: -24, y: -6),
            centred: Bool = false
        ) {
            self.centre = centre
            self.focus = focus
            self.closer = closer
            self.drift = drift
            self.centred = centred
        }
    }
}

extension Story.Camera.Rig {

    /// A rig that looks through a window onto a painting larger than the frame: the subject of every shot is held
    /// at the middle of `format`, whatever the zoom.
    public static func window(_ format: Motion.Format, closer: Double = 0.075) -> Self {
        Self(centre: format.point(at: Scale([0.5, 0.5])), focus: format.point(at: Scale([0.5, 0.5])), closer: closer, centred: true)
    }

    /// A rig for `format`: centred a little below the middle, its focus lower still, where figures stand.
    public init(_ format: Motion.Format, closer: Double = 0.075) {
        self.init(centre: format.point(at: Scale([0.5, 0.52])), focus: format.point(at: Scale([0.5, 0.65])), closer: closer)
    }
}

extension Story.Camera {

    /// The camera of `rig` at `push`, framed by `shots` at `time`.
    public init(_ rig: Rig, push: Double, shots: [Shot], at time: Rational) {
        let framed = Self.framing(shots, at: time, fallback: rig.centre)
        self.init(
            push: push,
            zoom: framed.zoom,
            subject: framed.subject,
            centre: rig.centre,
            focus: rig.focus,
            closer: rig.closer,
            drift: rig.drift,
            centred: rig.centred
        )
    }
}

extension Story.Camera {

    /// What the camera sees of its painting on `format`, at the painting's own depth.
    public func view(of format: Motion.Format) -> Picture.Plane.Rectangle {
        let (width, height) = (format.size.width.underlying / zoom, format.size.height.underlying / zoom)
        return Picture.Plane.Rectangle(
            x: .quantized(subject[0] - width / 2),
            y: .quantized(subject[1] - height / 2),
            width: .quantized(width),
            height: .quantized(height)
        )
    }
}

extension Story.Moment {

    /// The camera of `rig` at this moment, its framings on the subjects given, the rig's centre without one.
    public func camera(
        _ rig: Story.Camera.Rig,
        on subject: ((Story.Framing.Cue) -> Picture.Plane.Point<2>)? = nil
    ) -> Story.Camera {
        Story.Camera(rig, push: stage.push, shots: shots { subject?($0) ?? rig.centre }, at: stage.clock.instant ?? .zero)
    }
}
