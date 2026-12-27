public import Easing
public import Motion
public import Picture
public import Rational
import Threefry

extension Story.Transition {

    public enum Wash {}
}

extension Story.Transition.Wash {

    public static let span: Rational = 1.3

    public static let run = Easing<Double>.bezier(0.25, 0.35, 0.65, 0.8)

    public static func progress(at age: Rational) -> Double? {
        guard age < span else { return nil }
        return run.evaluated(at: Double(Swift.max(age, .zero)), from: 0, over: Double(span))
    }

    static func pool(_ centre: Picture.Plane.Point<2>, radius: Double, size: Double) -> Picture.Reveal {
        Picture.Reveal(
            [Picture.Reveal.Seed(centre, rx: radius, ry: radius, size: size)],
            key: Threefry.Key(seed: 77),
            harmonics: 40,
            roughness: 0.035,
            points: 720,
            softness: 9,
            displacement: (30, 0.012)
        )
    }

    static let strays: (least: Double, most: Double) = {
        let edge = pool(Picture.Plane.Point<2>([0, 0]), radius: 1, size: 1).outline(0)
        return edge.reduce(into: (least: Double.infinity, most: 0)) { strays, point in
            guard point[1] > 0, point[0].magnitude < 0.35 else { return }
            let reach = (point[0] * point[0] + point[1] * point[1]).squareRoot()
            strays = (Swift.min(strays.least, reach), Swift.max(strays.most, reach))
        }
    }()

    static let margin = 70.0

    public static func front(_ progress: Double, on format: Motion.Format) -> Picture.Reveal {
        let (width, height) = (format.size.width.underlying, format.size.height.underlying)
        let radius = 2.4 * Swift.max(width, height)
        let top = (radius - margin) / strays.most
        let corner = ((radius + height) * (radius + height) + width * width / 4).squareRoot()
        let foot = (corner + margin) / strays.least
        let size = (top + (foot - top) * Swift.min(Swift.max(progress, 0), 1)) / radius
        return pool(Picture.Plane.Point<2>([width / 2, -radius]), radius: radius, size: size)
    }
}

extension Story.Transition.Wash {

    public static func picture(
        of next: Picture,
        over last: Picture,
        at progress: Double,
        on format: Motion.Format,
        words: [Picture.Element] = [],
        leaving: [Picture.Element] = []
    ) -> Picture {
        let front = front(progress, on: format)
        var elements: [Picture.Element] = []
        elements.reserveCapacity(leaving.count + words.count + 3)
        elements.append(.layer(Picture.Layer(last)))
        elements.append(contentsOf: leaving)
        elements.append(.layer(Picture.Layer(Picture(next.elements + [front.mask()]))))
        elements.append(
            .layer(Picture.Layer(Picture(next.elements + [front.front([1], width: 46, softness: 12)]), opacity: Float(0.4 * wetness(progress)), blend: .multiply))
        )
        elements.append(contentsOf: words)
        return Picture(elements)
    }

    public static func left(_ progress: Double) -> Double {
        1 - Easing<Double>.smoothstep(from: 0, to: 0.3, at: progress)
    }

    public static func settled(_ progress: Double) -> Double {
        Easing<Double>.smoothstep(from: 0.75, to: 1, at: progress)
    }

    public static func wetness(_ progress: Double) -> Double {
        1 - Easing<Double>.smoothstep(from: 0.82, to: 0.97, at: progress)
    }
}
