import Dependency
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

    public func moment(_ index: Ordinal, at age: Rational?) -> Story.Moment {
        let layers = beats.layers
        let range = passage(of: index)
        let first = Int(bitPattern: range.lowerBound)
        let last = Int(bitPattern: range.upperBound)
        let origin = layers[first].lifetime.lowerBound
        var turns: [Story.Moment.Turn] = []
        var framings: [Story.Framing.Cue] = []
        let shown = Int(bitPattern: index)
        var cut = false
        for beat in first...last {
            let timed = layers[beat]
            if let opening = timed.content.beat.scene.opening {
                if beat == first {
                    framings.append(Story.Framing.Cue(at: 0, framing: opening))
                } else if beat <= shown {
                    framings = [Story.Framing.Cue(at: timed.lifetime.lowerBound - origin, framing: opening)]
                } else {
                    cut = true
                }
            }
            for (line, heard) in zip(timed.content.beat.scene.lines, timed.content.lines.layers) {
                let at = heard.lifetime.lowerBound - origin
                if let turn = line.turn {
                    turns.append(Story.Moment.Turn(turn, at: at))
                }
                if !cut, let framing = line.framing {
                    framings.append(Story.Framing.Cue(at: line.at == nil ? at - Story.Moment.anticipation : at, framing: framing, span: line.span))
                }
            }
        }
        var stage = stage(index, at: age)
        stage.entry = first > 0 ? way(after: first - 1) : .drains
        stage.exit = way(after: last)
        return Story.Moment(stage: stage, turns: turns, framings: framings, card: layers[Int(bitPattern: index)].content.card)
    }

    func way(after position: Int) -> Story.Transition.Way {
        let beat = beats.layers[position].content.beat
        return beat.way ?? beat.scene.way
    }

    func points(_ index: Ordinal, over points: Story.Transition.Gather.Points) -> Story.Transition.Gather.Points {
        let layers = beats.layers
        let range = passage(of: index)
        let first = Int(bitPattern: range.lowerBound)
        let last = Int(bitPattern: range.upperBound)
        var points = points
        if first > 0, let coming = layers[first - 1].content.beat.scene.leaving { points.coming = coming }
        if let leaving = layers[last].content.beat.scene.leaving { points.leaving = leaving }
        return points
    }

    func before(_ index: Ordinal, at rate: Rate) -> (scene: Story.Scene, moment: Story.Moment)? {
        let position = Int(bitPattern: index)
        guard position > 0, !beats.layers[position].content.beat.continues, way(after: position - 1) == .washes else { return nil }
        let previous = Ordinal(UInt(position - 1))
        guard let age = last(previous, at: rate) else { return nil }
        return (beats.layers[position - 1].content.beat.scene, moment(previous, at: age))
    }
}

extension Story.Schedule where Scene == Story.Scene {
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
                    if before != nil, let age = self.last(Ordinal(UInt(position - 1)), at: rate) {
                        let lines = try Titling.Subtitle(beats.layers[position - 1].content.lines.layers.map(\.content.words), at: place, style: style)
                        said = (lines, self.subtitled(Ordinal(UInt(position - 1)), lines, at: age))
                    }
                    let leaving = said
                    return { frame, kept throws(Typesetting.Error) in
                        let age = rate.start(of: Integer(Int(bitPattern: frame.position)))
                        let lines = self.subtitled(index, subtitle, at: age)
                        let over = Picture(subtitle, at: lines).elements
                        let moment = self.moment(index, at: age)
                        @Dependency(\.gather) var gather
                        let given = gather
                        let picture = withDependencies {
                            $0.font = face
                            $0.gather = self.points(index, over: given)
                        } operation: {
                            Result { () throws(Typesetting.Error) -> Picture in
                                guard let before, let progress = Story.Transition.Wash.progress(at: age) else {
                                    return try scene.picture(moment, format, over, kept)
                                }
                                let next = try scene.picture(moment, format, [], kept)
                                let last = kept.value { Story.Transition.Wash.Last() }
                                let under = try last.picture(before: index) { kept throws(Typesetting.Error) in
                                    try withDependencies {
                                        $0.gather = self.points(Ordinal(UInt(position - 1)), over: given)
                                    } operation: {
                                        Result { () throws(Typesetting.Error) -> Picture in try before.scene.picture(before.moment, format, [], kept) }
                                    }.get()
                                }
                                var coming = lines
                                coming.band = Swift.max(Story.Transition.Wash.settled(progress), Swift.min(1, lines.words.max() ?? 0))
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

    public func happened(_ what: some Hashable & Sendable, in name: Swift.String) -> [Rational] {
        events(in: name).filter { $0.names(what) }.map(\.at)
    }

    public func turned(by way: Story.Transition.Way) -> [Rational] {
        let layers = beats.layers
        return layers.indices.dropFirst().compactMap { position in
            guard !layers[position].content.beat.continues, self.way(after: position - 1) == way else { return nil }
            return layers[position].lifetime.lowerBound
        }
    }
}
