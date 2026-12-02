import Dependencies
import Easing
public import Film
public import ISO_14496_22
public import Motion
import Motion_Reel
public import Ordinal
public import Picture
public import Rational
import Timeline
public import Titling

extension Story.Schedule where Scene == Story.Scene {

    /// A schedule laid as `read` was recorded: each beat starts at its anchor and lasts until the next one starts
    /// (the last until the read's end), and each of its lines happens at its own anchor.
    public init(_ script: Story.Screenplay<Scene, Theme>, read: Story.Read) throws(Story.Read.Error) {
        var missing: [Swift.String] = []
        func instant(_ anchor: Story.Anchor?, _ name: Swift.String) -> Rational {
            guard let anchor else {
                missing.append("\(name): no anchor")
                return .zero
            }
            guard let instant = read.instant(anchor) else {
                missing.append("\(name): \(anchor)")
                return .zero
            }
            return instant
        }
        let beats = script.beats
        let starts = beats.map { instant($0.anchor, $0.name) }
        let lines = beats.map { beat in
            beat.scene.lines.map { line in
                let at = instant(line.at, beat.name)
                return at..<at
            }
        }
        guard missing.isEmpty else { throw .missing(missing) }
        for index in starts.indices.dropFirst() where starts[index] <= starts[index - 1] {
            throw .order(beats[index].name)
        }
        self.init(script, starts: starts, lines: lines, end: read.length)
    }
}

extension Story.Schedule where Scene == Story.Scene {

    /// What the place of beat `index` sees `age` into the beat, or as a still for nil: the stage of its passage,
    /// `stage(_:at:)`, and the instant of each turn and framing, counted from the start of the passage.
    public func moment(_ index: Ordinal, at age: Rational?) -> Story.Moment {
        let layers = beats.layers
        let range = passage(of: index)
        let first = Int(bitPattern: range.lowerBound)
        let last = Int(bitPattern: range.upperBound)
        let origin = layers[first].lifetime.lowerBound
        var turns: [Story.Moment.Turn] = []
        var framings: [Story.Framing.Cue] = []
        (first...last).forEach { beat in
            let timed = layers[beat]
            if let opening = timed.content.beat.scene.opening {
                framings.append(Story.Framing.Cue(at: beat == first ? 0 : timed.lifetime.lowerBound - origin, framing: opening))
            }
            for (line, heard) in zip(timed.content.beat.scene.lines, timed.content.lines.layers) {
                let at = heard.lifetime.lowerBound - origin
                if let turn = line.turn {
                    turns.append(Story.Moment.Turn(turn, at: at))
                }
                if let framing = line.framing {
                    framings.append(Story.Framing.Cue(at: line.at == nil ? at - Story.Moment.anticipation : at, framing: framing, span: line.span))
                }
            }
        }
        return Story.Moment(stage: stage(index, at: age), turns: turns, framings: framings, card: layers[Int(bitPattern: index)].content.card)
    }
}

extension Story.Stage {
    /// How long before its line a word comes in.
    public static var inking: Rational { 0.12 }

    /// When the words of each of `lines` stand on the frame: from a little before the line is heard until the
    /// next line's words come in, and never less than a fifth of a second. The last line's words have no end
    /// of their own (nil): they stay until their passage leaves.
    public static func cues(_ lines: [Range<Rational>]) -> [(from: Rational, until: Rational?)] {
        lines.indices.map { line in
            let from = lines[line].lowerBound - inking
            guard line + 1 < lines.count else { return (from, nil) }
            return (from, Swift.max(from + 0.2, lines[line + 1].lowerBound - inking))
        }
    }
}

extension Story.Schedule where Scene == Story.Scene {
    /// How much of each word of `subtitle`, the lines of beat `index`, shows at `clock` seconds into the beat,
    /// on a stage whose words fade with it: a line's words come in from a little before it is heard, one after
    /// another, and stay until the next line's come in; the last line's stay until the beat ends, and for good
    /// in a beat that rests.
    func subtitled(_ index: Ordinal, _ subtitle: Titling.Subtitle, at clock: Rational) -> Titling.Subtitle.Moment {
        let timed = self[index]
        let start = timed.lifetime.lowerBound
        let lines = timed.content.lines.layers.map { ($0.lifetime.lowerBound - start)..<($0.lifetime.upperBound - start) }
        let rests = timed.content.beat.rests
        let times = Story.Stage.cues(lines)
        let ink = rests ? 1 : Story.Stage(clock: .at(clock), length: timed.lifetime.upperBound - start).words
        return Titling.Subtitle.Moment(
            subtitle.words.map { word in
                guard times.indices.contains(word.line) else { return 0 }
                let from = times[word.line].from + 0.035 * Rational(word.index)
                let entering = Story.evaluated(Easing<Double>.settle, at: clock, from: from, over: 0.4)
                let leaving = times[word.line].until.map { Story.evaluated(Easing<Double>.depart, at: clock, from: $0 - 0.22, over: 0.2) } ?? 0
                return entering * (1 - leaving) * ink
            }
        )
    }

    /// The film this schedule lays, at `format` over `ground`: each beat a part over its lifetime, its place
    /// drawing each frame's moment with `face` bound as the frame's typeface and the beat's lines set as a
    /// `Titling.Subtitle` at `place` in `style` over it; its proofs those of `proofs(rate:)`. A frame is the
    /// beat's at the start of the frame.
    public func cut(
        _ format: Motion.Format,
        over ground: Picture.Color,
        face: ISO.`14496`.`22`.FontFile,
        subtitles style: Titling.Subtitle.Style,
        at place: Picture.Plane.Point<2>
    ) -> Film::Film.Cut<Swift.String> {
        let rate = format.rate
        let parts = beats.layers.indices.map { position in
            let index = Ordinal(UInt(position))
            let timed = beats.layers[position]
            return Timeline.Layer(
                Film::Film.Cut<Swift.String>.Drawing(keeping: timed.content.beat.name) { () throws(Typesetting.Error) in
                    let subtitle = try Titling.Subtitle(timed.content.lines.layers.map(\.content.words), at: place, style: style)
                    let scene = timed.content.beat.scene
                    return { frame, kept throws(Typesetting.Error) in
                        let age = rate.start(of: Integer(Int(bitPattern: frame.position)))
                        let over = Picture(subtitle, at: self.subtitled(index, subtitle, at: age)).elements
                        let moment = self.moment(index, at: age)
                        let picture = withDependencies {
                            $0.font = face
                        } operation: {
                            Result { () throws(Typesetting.Error) -> Picture in
                                try scene.picture(moment, format, over, kept)
                            }
                        }
                        return try picture.get()
                    }
                },
                over: timed.lifetime
            )
        }
        return Film::Film.Cut(format, over: ground, parts: Timeline.Stack(parts), proofs: Film::Film.Cut.Proofs(parts: proofs(rate: rate)))
    }
}
