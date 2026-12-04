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
        var stage = stage(index, at: age)
        stage.entry = first > 0 ? way(after: first - 1) : .drains
        stage.exit = way(after: last)
        return Story.Moment(stage: stage, turns: turns, framings: framings, card: layers[Int(bitPattern: index)].content.card)
    }

    /// The way the beat at `position` gives way to the next: the beat's own, or its place's.
    func way(after position: Int) -> Story.Transition.Way {
        let beat = beats.layers[position].content.beat
        return beat.way ?? beat.scene.way
    }

    /// The last frame of the passage before beat `index`, where that passage leaves whole and beat `index`, the
    /// first of its own passage, is washed over it; nil otherwise.
    func before(_ index: Ordinal, at rate: Rate) -> (scene: Story.Scene, moment: Story.Moment)? {
        let position = Int(bitPattern: index)
        guard position > 0, !beats.layers[position].content.beat.continues, way(after: position - 1) == .washes else { return nil }
        let previous = Ordinal(UInt(position - 1))
        guard let age = last(previous, at: rate) else { return nil }
        return (beats.layers[position - 1].content.beat.scene, moment(previous, at: age))
    }
}

extension Story.Schedule where Scene == Story.Scene {
    /// How much of each word of `subtitle`, the lines of beat `index`, shows at `clock` seconds into the beat,
    /// on a stage whose words fade with it: a line's words come in from a little before it is heard, one after
    /// another, and stay until the next line's come in; the last line's stay until the beat ends, and for good
    /// in a beat that rests, and to the last frame of a beat whose passage leaves whole, washed over.
    func subtitled(_ index: Ordinal, _ subtitle: Titling.Subtitle, at clock: Rational) -> Titling.Subtitle.Moment {
        let timed = self[index]
        let start = timed.lifetime.lowerBound
        let lines = timed.content.lines.layers.map { ($0.lifetime.lowerBound - start)..<($0.lifetime.upperBound - start) }
        let rests = timed.content.beat.rests
        let times = Story.Stage.cues(lines)
        let position = Int(bitPattern: index)
        let ends = position == beats.layers.indices.last || !beats.layers[position + 1].content.beat.continues
        let exit: Story.Transition.Way = ends ? way(after: position) : .drains
        let ink = rests ? 1 : Story.Stage(clock: .at(clock), length: timed.lifetime.upperBound - start, exit: exit).words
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
    /// beat's at the start of the frame. The words that stand on the last frame of the passage before go as the
    /// wash sets in. A passage that is washed in lies over the last frame of the one before, as far as the wash
    /// has run. The lines said now are read from their first word: they lie over the wash, not under it, and
    /// their band comes with them, or as the wash reaches the foot.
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
                    let before = self.before(index, at: rate)
                    var said: (lines: Titling.Subtitle, moment: Titling.Subtitle.Moment)?
                    if before != nil, beats.layers[position - 1].content.beat.subtitled, let age = self.last(Ordinal(UInt(position - 1)), at: rate) {
                        let lines = try Titling.Subtitle(beats.layers[position - 1].content.lines.layers.map(\.content.words), at: place, style: style)
                        said = (lines, self.subtitled(Ordinal(UInt(position - 1)), lines, at: age))
                    }
                    let leaving = said
                    return { frame, kept throws(Typesetting.Error) in
                        let age = rate.start(of: Integer(Int(bitPattern: frame.position)))
                        let lines = timed.content.beat.subtitled ? self.subtitled(index, subtitle, at: age) : Titling.Subtitle.Moment(subtitle.words.map { _ in 0 }, band: 0)
                        let over = Picture(subtitle, at: lines).elements
                        let moment = self.moment(index, at: age)
                        let picture = withDependencies {
                            $0.font = face
                        } operation: {
                            Result { () throws(Typesetting.Error) -> Picture in
                                guard let before, let progress = Story.Transition.Wash.progress(at: age) else {
                                    return try scene.picture(moment, format, over, kept)
                                }
                                let next = try scene.picture(moment, format, [], kept)
                                let last = kept.value { Story.Transition.Wash.Last() }
                                let under = try last.picture(before: index) { kept throws(Typesetting.Error) in
                                    try before.scene.picture(before.moment, format, [], kept)
                                }
                                var coming = lines
                                if timed.content.beat.subtitled { coming.band = Swift.max(Story.Transition.Wash.settled(progress), Swift.min(1, lines.words.max() ?? 0)) }
                                let left = Story.Transition.Wash.left(progress)
                                let going: [Picture.Element] =
                                    leaving.map { said in
                                        Picture(said.lines, at: Titling.Subtitle.Moment(said.moment.words.map { $0 * left }, band: said.moment.band * left)).elements
                                    } ?? []
                                return Story.Transition.Wash.picture(of: next, over: under, at: progress, on: format, words: Picture(subtitle, at: coming).elements, leaving: going)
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

extension Story.Schedule where Scene == Story.Scene {

    /// What happens in the picture of the beat named `name`, as its place says, at the instants of the film, in
    /// order: only what happens while the beat is on screen. A place counts from the start of its passage, so
    /// what a beat that continues a passage shows is found under that beat's own name.
    public func events(in name: Swift.String) -> [Story.Event] {
        guard let index = index(of: name) else { return [] }
        let layers = beats.layers
        let timed = layers[Int(bitPattern: index)]
        let origin = layers[Int(bitPattern: passage(of: index).lowerBound)].lifetime.lowerBound
        return timed.content.beat.scene.events(moment(index, at: nil).stage)
            .map { event in
                var event = event
                event.at += origin
                return event
            }
            .filter { timed.lifetime.contains($0.at) }
            .sorted { $0.at < $1.at }
    }

    /// The instants of the film at which `what` happens in the picture of the beat named `name`, in order; none
    /// where the beat's place never says so.
    public func happened(_ what: some Hashable & Sendable, in name: Swift.String) -> [Rational] {
        events(in: name).filter { $0.names(what) }.map(\.at)
    }

    /// The instants of the film at which one passage gives way to the next by `way`, in order: the start of each
    /// passage that comes so. A wash runs down the page from there for `Story.Transition.Wash.span`.
    public func turned(by way: Story.Transition.Way) -> [Rational] {
        let layers = beats.layers
        return layers.indices.dropFirst().compactMap { position in
            guard !layers[position].content.beat.continues, self.way(after: position - 1) == way else { return nil }
            return layers[position].lifetime.lowerBound
        }
    }
}
