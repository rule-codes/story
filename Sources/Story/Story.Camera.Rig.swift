public import Picture
public import Rational
public import Vector

extension Story.Camera {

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

    public static func window(_ format: Motion.Format, closer: Double = 0.075) -> Self {
        Self(centre: format.point(at: Scale([0.5, 0.5])), focus: format.point(at: Scale([0.5, 0.5])), closer: closer, centred: true)
    }

    public init(_ format: Motion.Format, closer: Double = 0.075) {
        self.init(centre: format.point(at: Scale([0.5, 0.52])), focus: format.point(at: Scale([0.5, 0.65])), closer: closer)
    }
}

extension Story.Camera {

    public init(_ rig: Rig, push: Double, shots: [Shot], at time: Rational) {
        self.init(rig, push: push, framed: Self.framing(shots, at: time, fallback: rig.centre))
    }

    fileprivate init(_ rig: Rig, push: Double, framed: (zoom: Double, subject: Picture.Plane.Point<2>)) {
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

    public func camera(
        _ rig: Story.Camera.Rig,
        on subject: ((Story.Framing.Cue) -> Picture.Plane.Point<2>)? = nil
    ) -> Story.Camera {
        let time = stage.clock.instant ?? .zero
        var framed: (zoom: Double, subject: Picture.Plane.Point<2>)?
        eachShot(
            { subject?($0) ?? rig.centre },
            opening: nil,
            span: Story.Camera.Shot.span,
            each: { shot in
                framed = framed.map { Story.Camera.gliding($0, to: shot, at: time) } ?? (shot.zoom, shot.subject)
            }
        )
        return Story.Camera(rig, push: stage.push, framed: framed ?? (1, rig.centre))
    }
}
