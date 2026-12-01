public import Easing
import Ordinal
public import Picture
public import Rational

extension Story {

    /// What a place sees when it draws: the stage of its passage, the instant each turn of the passage happens, the
    /// framings the camera takes, and the lines of its beat that were never heard, which a card shows instead. One
    /// type serves every place: a place asks for its own turns by value, `moment.at(Turn.enters)`, and never sees
    /// another place's.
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

    /// A moment that stands still: every easing is finished and no turn has an instant.
    public static let still = Self(stage: .still)

    /// How long before its line a framing is taken, so the camera is moving as the line is said.
    public static var anticipation: Rational { 0.15 }

    /// The instant `turn` first happens, or never when the passage does not carry it.
    public func at<T: Hashable & Sendable>(_ turn: T) -> Rational? {
        let erased = Story.Turn(turn)
        return turns.first { $0.turn == erased }?.at
    }

    /// `easing` from `delay` after `turn` over `span`, at the stage's clock; 1 for a still.
    public func eased<T: Hashable & Sendable>(
        _ easing: Easing<Double>,
        after turn: T,
        by delay: Rational = .zero,
        over span: Rational
    ) -> Double {
        guard let instant = at(turn) else { return stage.isLive ? 0 : 1 }
        return stage.eased(easing, from: instant + delay, over: span)
    }

    /// Whether the line that takes `cue` is said at `turn` or after it. A place that looks elsewhere from a turn on
    /// asks this of the cue, never of the clock: a shot's subject is the same while the camera moves to it.
    public func taken<T: Hashable & Sendable>(_ cue: Story.Framing.Cue, from turn: T) -> Bool {
        guard let instant = at(turn) else { return false }
        return cue.at + Self.anticipation >= instant
    }

    /// The camera's shots for the moment's framings: each framing's zoom, on the subject the place gives its cue.
    public func shots(
        _ subject: (Story.Framing.Cue) -> Picture.Plane.Point<2>,
        opening: Story.Camera.Shot? = nil,
        span: Rational = 1.2
    ) -> [Story.Camera.Shot] {
        var result: [Story.Camera.Shot] = opening.map { [$0] } ?? []
        for cue in framings {
            guard let zoom = cue.framing.zoom else { continue }
            result.append(
                Story.Camera.Shot(
                    at: result.isEmpty ? 0 : cue.at,
                    zoom: zoom,
                    subject: cue.framing.subject ?? subject(cue),
                    span: cue.span ?? span
                )
            )
        }
        return result.isEmpty ? [Story.Camera.Shot(at: 0, zoom: 1, subject: subject(Story.Framing.Cue(at: 0, framing: .wide)))] : result
    }
}
