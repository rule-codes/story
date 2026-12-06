import Easing
public import Motion
public import Picture
public import Rational
import Threefry

extension Story.Transition {

    /// A painting that gathers: it contracts to a point as its passage leaves, and the next spreads from that
    /// point as it comes, so that one cut is one movement of the paint.
    public enum Gather {}
}

extension Story.Transition.Gather {

    /// How long a painting takes to spread over the page as its passage comes.
    public static let spread: Rational = 1.1

    /// How much of the page the painting still covers at the cut itself: a small pool, so that the paper is
    /// never bare and what the two passages share is seen to stay.
    public static let least = 0.05

    /// What of a page of `format` the painting covers at `progress`, around `centre`: a pool with a rough edge,
    /// the same edge on every frame. Nothing of the page is covered at 0 and all of it at 1.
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

    /// `painting` as far as it covers the page at `progress`, on `paper`, with `lettering` cut as the painting
    /// is and `words` over it whole. The pool's edge is wet, so the paint is a little darker along it.
    public static func picture(of painting: Picture, on paper: Picture, at progress: Double, around centre: Picture.Plane.Point<2>, on format: Motion.Format, lettering: [Picture.Element] = [], words: [Picture.Element] = []) -> Picture {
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

    /// How far the painting of a live passage covers the page under `transition`, where it gathers, and whether
    /// it is leaving: from 0 to 1 as the passage comes by draining, 1 to 0 as it leaves by draining, and `nil`
    /// while it covers all of it. A painting that is `standing` covers the page as its passage comes.
    public func gathered(_ transition: Story.Transition, standing: Bool = false) -> (covered: Double, leaving: Bool)? {
        guard clock.isLive, transition.gathers else { return nil }
        let least = Story.Transition.Gather.least
        var coming = 1.0
        var going = 1.0
        if entry == .drains, !standing {
            // It spreads sooner than it would at an even pace, so that the pool shows what it uncovers early.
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
