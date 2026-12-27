public import Picture
import Product_Macro
public import Rational
public import Vector

extension Story.Camera {

    @Memberwise
    public struct Rig: Sendable, Hashable {
        public var centre: Picture.Plane.Point<2>
        public var focus: Picture.Plane.Point<2>
        public var closer: Double = 0.075
        public var drift: Vector<2, Double> = Vector<2, Double>(x: -24, y: -6)
        public var centred: Bool = false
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
        var framed = (zoom: 1.0, subject: rig.centre)
        var opens = true
        eachShot(
            { subject?($0) ?? rig.centre },
            opening: nil,
            span: Story.Camera.Shot.span,
            each: { shot in
                framed = opens ? (shot.zoom, shot.subject) : Story.Camera.gliding(framed, to: shot, at: time)
                opens = false
            }
        )
        return Story.Camera(rig, push: stage.push, framed: framed)
    }
}
