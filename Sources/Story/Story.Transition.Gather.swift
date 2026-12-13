import Easing
public import Motion
public import Picture
public import Rational
import Threefry

extension Story.Transition {

    public enum Gather {}
}

extension Story.Transition.Gather {

    public static let spread: Rational = 1.1

    public static let least = 0.05

    public static func pool(_ progress: Double, around centre: Picture.Plane.Point<2>, on format: Motion.Format) -> Picture.Reveal {
        let (width, height) = (format.size.width.underlying, format.size.height.underlying)
        let at = Picture.Plane.Point<2>([Swift.min(Swift.max(centre[0], 0.1 * width), 0.9 * width), Swift.min(Swift.max(centre[1], 0.1 * height), 0.8 * height)])
        let (across, down) = (Swift.max(at[0], width - at[0]), Swift.max(at[1], height - at[1]))
        let radius = 1.45 * (across * across + down * down).squareRoot()
        return Picture.Reveal(
            [Picture.Reveal.Seed(at, rx: radius, ry: radius, size: Swift.min(Swift.max(progress, 0), 1))],
            key: Threefry.Key(seed: 78),
            harmonics: 24,
            roughness: 0.16,
            points: 360,
            softness: 7,
            displacement: (22, 0.014)
        )
    }

    public static func picture(
        of painting: Picture,
        on paper: Picture,
        at progress: Double,
        around centre: Picture.Plane.Point<2>,
        on format: Motion.Format,
        lettering: [Picture.Element] = [],
        words: [Picture.Element] = []
    ) -> Picture {
        let pool = pool(progress, around: centre, on: format)
        return Picture(
            [
                .layer(Picture.Layer(paper)),
                .layer(Picture.Layer(Picture(painting.elements + [pool.mask()]))),
                .layer(Picture.Layer(Picture(painting.elements + [pool.front([1], width: 34, softness: 10)]), opacity: 0.3, blend: .multiply)),
            ] + (lettering.isEmpty ? [] : [.layer(Picture.Layer(Picture(lettering + [pool.mask()]), blend: .multiply))]) + words
        )
    }
}

extension Story.Stage {

    public func gathered(_ transition: Story.Transition, arrival: Story.Transition.Gather.Arrival = .drained) -> (covered: Double, leaving: Bool)? {
        guard clock.isLive, transition.gathers else { return nil }
        let least = Story.Transition.Gather.least
        var coming = 1.0
        var going = 1.0
        if entry == .drains, arrival == .drained {
            let even = eased(Easing<Double>.glide, from: 0, over: Story.Transition.Gather.spread)
            coming = least + (1 - least) * (0.65 * even + 0.35 * eased(Easing<Double>.settle, from: 0, over: Story.Transition.Gather.spread))
        }
        if exit == .drains, let length, let start = sink(transition) {
            going = 1 - (1 - least) * eased(Easing<Double>.glide, from: start, over: length - start)
        }
        let covered = Swift.min(coming, going)
        return covered < 1 ? (covered, going < coming) : nil
    }
}
