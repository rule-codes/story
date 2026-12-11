public import Cardinal
import Dependency
public import Film
public import ISO_14496_22
public import Motion
import Motion_Reel
import Ordinal
public import Picture
public import Rational
import Timeline

extension Story {

    public struct Proof: Sendable {
        public var name: Swift.String
        public var format: Motion.Format
        public var length: Rational
        public var picture: @Sendable (Rational?) throws(Typesetting.Error) -> Picture

        public init(name: Swift.String, format: Motion.Format, length: Rational, picture: @escaping @Sendable (Rational?) throws(Typesetting.Error) -> Picture) {
            self.name = name
            self.format = format
            self.length = length
            self.picture = picture
        }
    }
}

extension Story.Proof {
    public static var lead: Rational { 1 }
    public static var spacing: Rational { 1.5 }
    public static var tail: Rational { 4 }

    public init<P: Story.Place>(_ name: Swift.String, on format: Motion.Format = .wide, _ place: P, turns: [P.Turn], framing: Story.Framing = .wide) {
        let timed = turns.enumerated().map { index, turn in
            Story.Moment.Turn(turn, at: Self.lead + Self.spacing * Rational(index))
        }
        let length = Self.lead + Self.spacing * Rational(timed.count) + Self.tail
        self.init(name: name, format: format, length: length) { seconds throws(Typesetting.Error) in
            let stage = seconds.map { Story.Stage(clock: .at($0), length: length) } ?? .still
            let moment = Story.Moment(stage: stage, turns: timed, framings: [Story.Framing.Cue(at: 0, framing: framing)])
            return try place.picture(moment, on: format)
        }
    }

    public init<P: Story.Place>(_ name: Swift.String, on format: Motion.Format = .wide, _ place: P, framing: Story.Framing = .wide) where P.Turn: CaseIterable {
        self.init(name, on: format, place, turns: Swift.Array(P.Turn.allCases), framing: framing)
    }
}

extension Story.Proof {
    public func film(over ground: Picture.Color, face: ISO.`14496`.`22`.FontFile) -> Film::Film.Cut<Swift.String> {
        let rate = format.rate
        let part = Timeline.Layer(
            Film::Film.Cut<Swift.String>.Drawing(keeping: name) { () throws(Typesetting.Error) in
                { frame, _ throws(Typesetting.Error) in
                    let age = rate.start(of: Integer(Int(bitPattern: frame.position)))
                    let made = withDependencies {
                        $0.font = face
                    } operation: {
                        Result { () throws(Typesetting.Error) -> Picture in try self.picture(age) }
                    }
                    return try made.get()
                }
            },
            over: 0..<length
        )
        return Film::Film.Cut(format, over: ground, parts: Timeline.Stack([part]))
    }
}

extension Story.Proof {
    public static var shown: Rational { 1.5 }

    public static func sheet(
        _ proofs: [Self],
        on format: Motion.Format = .wide,
        over ground: Picture.Color,
        face: ISO.`14496`.`22`.FontFile,
        ink: Picture.Color,
        named name: Swift.String = "gallery",
        columns: Cardinal = 8
    ) -> Film::Film.Cut<Swift.String> {
        let frame = (width: format.size.width.underlying, height: format.size.height.underlying)
        let rate = format.rate
        let parts = proofs.indices.map { index in
            let proof = proofs[index]
            return Timeline.Layer(
                Film::Film.Cut<Swift.String>.Drawing(proof.name) { () throws(Typesetting.Error) in
                    let size = (width: proof.format.size.width.underlying, height: proof.format.size.height.underlying)
                    let placed = Picture.Transform(
                        placing: Picture.Plane.Point<2>([size.width / 2, 0]),
                        at: Picture.Plane.Point<2>([frame.width / 2, 0]),
                        scale: Swift.min(1, 0.92 * frame.height / size.height)
                    )
                    let label = try Typesetting.Text(proof.name, font: face, size: 64)
                    let picture: Picture = [
                        .group(Picture.Group(try proof.picture(proof.length - Self.shown), transform: placed)),
                        label.placed(
                            Picture.Shape.Fill(.solid(ink)),
                            at: Picture.Plane.Point<2>([frame.width / 2, frame.height - 40]),
                            anchor: .center
                        ),
                    ]
                    return { _ in picture }
                },
                over: rate.start(of: Integer(index))..<rate.start(of: Integer(index + 1))
            )
        }
        let sheet = Motion.Reel<Swift.String>.Sheet(frames: proofs.indices.map { Ordinal(UInt($0)) }, columns: columns)
        return Film::Film.Cut(
            format,
            over: ground,
            parts: Timeline.Stack(parts),
            proofs: Film::Film.Cut.Proofs(reel: [name: Motion.Reel<Swift.String>.Proof(sheets: [sheet])])
        )
    }
}
