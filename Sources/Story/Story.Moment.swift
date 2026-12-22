public import Easing
import Ordinal
public import Picture
public import Rational

extension Story {

    public struct Moment: Sendable {
        public var stage: Story.Stage
        public var turns: [Turn]
        public var framings: [Story.Framing.Cue]
        public var card: [[Swift.String]]

        public init(
            stage: Story.Stage,
            turns: [Turn] = [],
            framings: [Story.Framing.Cue] = [],
            card: [[Swift.String]] = []
        ) {
            self.stage = stage
            self.turns = turns
            self.framings = framings
            self.card = card
        }
    }
}

extension Story.Moment {

    public static let still = Self(stage: .still)

    public static let anticipation: Rational = 0.15

    public func at<T: Hashable & Sendable>(_ turn: T) -> Rational? {
        let erased = Story.Turn(turn)
        return turns.first { $0.turn == erased }?.at
    }

    public func eased<T: Hashable & Sendable>(
        _ easing: Easing<Double>,
        after turn: T,
        by delay: Rational = .zero,
        over span: Rational
    ) -> Double {
        guard let instant = at(turn) else { return stage.isLive ? 0 : 1 }
        return stage.eased(easing, from: instant + delay, over: span)
    }

    public func taken<T: Hashable & Sendable>(_ cue: Story.Framing.Cue, from turn: T) -> Bool {
        guard let instant = at(turn) else { return false }
        return cue.at + Self.anticipation >= instant
    }

    public func shots(
        _ subject: (Story.Framing.Cue) -> Picture.Plane.Point<2>,
        opening: Story.Camera.Shot? = nil,
        span: Rational = Story.Camera.Shot.span
    ) -> [Story.Camera.Shot] {
        var result: [Story.Camera.Shot] = []
        eachShot(subject, opening: opening, span: span, each: { result.append($0) })
        return result
    }

    func eachShot(
        _ subject: (Story.Framing.Cue) -> Picture.Plane.Point<2>,
        opening: Story.Camera.Shot?,
        span: Rational,
        each body: (Story.Camera.Shot) -> Void
    ) {
        var isFirst = true
        if let opening {
            body(opening)
            isFirst = false
        }
        for cue in framings {
            guard let zoom = cue.framing.zoom else { continue }
            body(
                Story.Camera.Shot(
                    at: isFirst ? 0 : cue.at,
                    zoom: zoom,
                    subject: cue.framing.subject ?? subject(cue),
                    span: cue.span ?? span
                )
            )
            isFirst = false
        }
        if isFirst {
            body(Story.Camera.Shot(at: 0, zoom: 1, subject: subject(Story.Framing.Cue(at: 0, framing: .wide))))
        }
    }
}

extension Story.Moment: Swift.Equatable {}
extension Story.Moment: Swift.Hashable {}
