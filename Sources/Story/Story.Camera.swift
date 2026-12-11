import Easing
public import Picture
public import Rational
public import Vector

extension Story {

    public struct Camera: Sendable, Hashable {
        public var push: Double
        public var focus: Picture.Plane.Point<2>
        public var closer: Double
        public var drift: Vector<2, Double>
        public var zoom: Double
        public var subject: Picture.Plane.Point<2>
        public var centre: Picture.Plane.Point<2>
        public var centred: Bool
        public var held: Double?
        public var lie: Story.Lie = .asMade

        public init(
            push: Double,
            zoom: Double = 1,
            subject: Picture.Plane.Point<2>,
            centre: Picture.Plane.Point<2>,
            focus: Picture.Plane.Point<2>,
            closer: Double = 0.075,
            drift: Vector<2, Double> = Vector<2, Double>(x: -24, y: -6),
            centred: Bool = false
        ) {
            self.push = push
            self.zoom = zoom
            self.subject = subject
            self.centre = centre
            self.focus = focus
            self.closer = closer
            self.drift = drift
            self.centred = centred
        }
    }
}

extension Story.Camera {

    public static func framing(
        _ shots: [Shot],
        at time: Rational,
        fallback: Picture.Plane.Point<2>
    ) -> (zoom: Double, subject: Picture.Plane.Point<2>) {
        guard let first = shots.first else { return (1, fallback) }
        var zoom = first.zoom
        var subject = first.subject
        for shot in shots.dropFirst() {
            let progress = Story.evaluated(Easing<Double>.glide, at: time, from: shot.at, over: shot.span)
            zoom += (shot.zoom - zoom) * progress
            subject = Picture.Plane.Point<2>([
                subject[0] + (shot.subject[0] - subject[0]) * progress,
                subject[1] + (shot.subject[1] - subject[1]) * progress,
            ])
        }
        return (zoom, subject)
    }

    public func framed(_ shots: [Shot], at time: Rational) -> Self {
        var camera = self
        (camera.zoom, camera.subject) = Self.framing(shots, at: time, fallback: centre)
        return camera
    }

    public func texture(depth: Double) -> Double {
        if let held { return 1 / held }
        return 1 / ((1 + closer * depth * push) * zoom)
    }

    public func transform(depth: Double) -> Picture.Transform {
        let scale = 1 + closer * depth * push
        let movedX = drift.x * depth * push + focus[0] * (1 - scale)
        let movedY = drift.y * depth * push + focus[1] * (1 - scale)
        let near = centred ? 1 : Easing<Double>.clamped((zoom - 1) / 1.5)
        let held0X = subject[0] * scale + movedX
        let held0Y = subject[1] * scale + movedY
        let heldX = held0X + (centre[0] - held0X) * near
        let heldY = held0Y + (centre[1] - held0Y) * near
        let shiftX = heldX - held0X * zoom
        let shiftY = heldY - held0Y * zoom
        return Picture.Transform(rows: [
            [lie.scale * scale * zoom, 0, lie.scale * (movedX * zoom + shiftX) + lie.offset.x],
            [0, lie.scale * scale * zoom, lie.scale * (movedY * zoom + shiftY) + lie.offset.y],
        ])
    }
}
