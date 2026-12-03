public import Easing
public import Motion
public import Picture
public import Rational
import Threefry

extension Story.Transition {

    /// A wash that runs down the page, and takes the next passage with it over the one before.
    public enum Wash {}
}

extension Story.Transition.Wash {

    /// How long the wash takes from the top of the page to its foot.
    public static let span: Rational = 1.3

    /// How the wash runs: it sets off at once and slows down the page, and still runs as it leaves the foot, so
    /// that its edge does not stand there.
    public static let run = Easing<Double>.bezier(0.25, 0.35, 0.65, 0.8)

    /// How far the wash has run `age` into the passage it brings, from 0 above the page to 1 below it, or nil
    /// once it has left the page.
    public static func progress(at age: Rational) -> Double? {
        guard age < span else { return nil }
        return run.evaluated(at: Double(Swift.max(age, .zero)), from: 0, over: Double(span))
    }

    /// The pool a wash is the lower edge of, one unit in radius: its edge is rough, the same on every frame, so
    /// that the wash runs down as one edge.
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

    /// How far the pool's edge lies from its centre along the stretch that crosses a page, as shares of its
    /// radius: the least and the most.
    static let strays: (least: Double, most: Double) = {
        let edge = pool(Picture.Plane.Point<2>([0, 0]), radius: 1, size: 1).outline(0)
        let across = edge.filter { $0[1] > 0 && Swift.abs($0[0]) < 0.35 }.map { ($0[0] * $0[0] + $0[1] * $0[1]).squareRoot() }
        return (across.min() ?? 1, across.max() ?? 1)
    }()

    /// How far past the page's edges the wash starts and ends, for the softness of its edge.
    static let margin = 70.0

    /// What the wash has covered of a page of `format` at `progress`: a pool that hangs from far above the page,
    /// its lower edge rough and a little lower in the middle. Nothing of the page is covered at 0 and all of it
    /// at 1.
    public static func front(_ progress: Double, on format: Motion.Format) -> Picture.Reveal {
        let (width, height) = (format.size.width.underlying, format.size.height.underlying)
        let radius = 2.4 * Swift.max(width, height)
        // At 0 the lowest of the edge is a margin above the page's top; at 1 the highest of it is a margin past
        // the page's lower corners, which lie furthest from the pool's centre.
        let top = (radius - margin) / strays.most
        let corner = ((radius + height) * (radius + height) + width * width / 4).squareRoot()
        let foot = (corner + margin) / strays.least
        let size = (top + (foot - top) * Swift.min(Swift.max(progress, 0), 1)) / radius
        return pool(Picture.Plane.Point<2>([width / 2, -radius]), radius: radius, size: size)
    }

    /// Where the wash's edge is on the page's middle line at `progress`, before it strays, counted down from the
    /// page's top.
    public static func edge(_ progress: Double, on format: Motion.Format) -> Double {
        let reveal = front(progress, on: format)
        return reveal.seeds[0].center[1] + reveal.seeds[0].ry * reveal.seeds[0].size
    }
}

extension Story.Transition.Wash {

    /// `next`, as far as the wash has run at `progress`, over `last`, the last frame of the passage before: the
    /// wash's edge is wet, so what it has just covered is darker for a moment. `words` lie over it all, whole:
    /// what is said as the wash runs is read from its first word, wherever the wash is. `leaving`, the words that
    /// stood over the last frame as far as `left(_:)` still shows them, lie over that frame and under the wash.
    public static func picture(
        of next: Picture,
        over last: Picture,
        at progress: Double,
        on format: Motion.Format,
        words: [Picture.Element] = [],
        leaving: [Picture.Element] = []
    ) -> Picture {
        let front = front(progress, on: format)
        return Picture(
            [.layer(Picture.Layer(last))] + leaving + [
                .layer(Picture.Layer(Picture(next.elements + [front.mask()]))),
                .layer(Picture.Layer(Picture(next.elements + [front.front([1], width: 46, softness: 12)]), opacity: Float(0.4 * wetness(progress)), blend: .multiply)),
            ] + words
        )
    }

    /// How much is left at `progress` of the words that stood over the last frame of the passage before: they
    /// are whole as the wash sets off, go as it sets in, and are gone long before it reaches them.
    public static func left(_ progress: Double) -> Double {
        1 - Easing<Double>.smoothstep(from: 0, to: 0.3, at: progress)
    }

    /// How far the wash has settled at the page's foot at `progress`: what lies under the words said now is
    /// covered from then on, whether or not a word stands there yet.
    public static func settled(_ progress: Double) -> Double {
        Easing<Double>.smoothstep(from: 0.75, to: 1, at: progress)
    }

    /// How wet the wash's edge is at `progress`: wet while it runs, and dry as it leaves the page's foot, so
    /// that no line of it stays there once the page is covered.
    public static func wetness(_ progress: Double) -> Double {
        1 - Easing<Double>.smoothstep(from: 0.82, to: 0.97, at: progress)
    }
}
