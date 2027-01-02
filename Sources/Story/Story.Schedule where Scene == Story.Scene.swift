import Dependency
import Easing
public import Film
public import ISO_14496_22
public import Motion
import Motion_Reel
public import Ordinal
public import Picture
public import Rational
import Standard_Library_Extensions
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
        for (beat, (earlier, start)) in zip(beats.dropFirst(), zip(starts, starts.dropFirst())) where start <= earlier {
            throw .order(beat.name)
        }
        self.init(script, starts: starts, lines: lines, end: read.length)
    }
}

extension Story.Schedule where Scene == Story.Scene {

    public func moment(_ index: Ordinal, at age: Rational?) -> Story.Moment? {
        passage(at: index)?.moment(at: age)
    }
}

extension Story.Schedule where Scene == Story.Scene {

    public func cut(
        _ format: Motion.Format,
        over ground: Picture.Color,
        face: ISO.`14496`.`22`.FontFile,
        subtitles style: Titling.Subtitle.Style,
        at place: Picture.Plane.Point<2>
    ) -> Film::Film.Cut<Swift.String> {
        let rate = format.rate
        let parts = beats.layers.indices.compactMap { Passage(beats.layers, at: $0) }.map { passage in
            let index = Ordinal(UInt(clamping: passage.position))
            let timed = passage.shown
            return Timeline.Layer(
                Film::Film.Cut<Swift.String>.Drawing(keeping: timed.content.beat.name) { () throws(Typesetting.Error) in
                    func subtitles(_ passage: Passage) throws(Typesetting.Error) -> Titling.Subtitle {
                        let said = passage.shown.content
                        return try Titling.Subtitle(said.beat.subtitled ? said.lines.layers.map({ $0.content.words }) : [], at: place, style: style)
                    }
                    let subtitle = try subtitles(passage)
                    let scene = timed.content.beat.scene
                    let last = try passage.before(at: rate).map { before throws(Typesetting.Error) in
                        let lines = try subtitles(before.passage)
                        return (
                            scene: before.passage.shown.content.beat.scene,
                            passage: before.passage,
                            moment: before.passage.moment(at: before.age),
                            lines: lines,
                            said: before.passage.subtitled(lines, at: before.age)
                        )
                    }
                    return { frame, kept throws(Typesetting.Error) in
                        let age = rate.start(of: Integer(Int(bitPattern: frame.position)))
                        let lines = passage.subtitled(subtitle, at: age)
                        let over = Picture(subtitle, at: lines).elements
                        let moment = passage.moment(at: age)
                        @Dependency(\.gather) var gather
                        let given = gather
                        return try Story.drawn(
                            with: {
                                $0.font = face
                                $0.gather = passage.points(over: given)
                            },
                            drawing: { () throws(Typesetting.Error) in
                                guard let last, let progress = Story.Transition.Wash.progress(at: age) else {
                                    return try scene.picture(moment, format, over, kept)
                                }
                                let next = try scene.picture(moment, format, [], kept)
                                let held = kept.value { Story.Transition.Wash.Last() }
                                let under = try held.picture(before: index) { kept throws(Typesetting.Error) in
                                    try Story.drawn(
                                        with: { $0.gather = last.passage.points(over: given) },
                                        drawing: { () throws(Typesetting.Error) in try last.scene.picture(last.moment, format, [], kept) }
                                    )
                                }
                                var coming = lines
                                coming.band = Swift.max(Story.Transition.Wash.settled(progress), Swift.min(1, lines.words.max() ?? 0))
                                let left = Story.Transition.Wash.left(progress)
                                let said = Titling.Subtitle.Moment(last.said.words.map { $0 * left }, band: last.said.band * left)
                                let going = Picture(last.lines, at: said).elements
                                return Story.Transition.Wash.picture(of: next, over: under, at: progress, on: format, words: Picture(subtitle, at: coming).elements, leaving: going)
                            }
                        )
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
        guard let passage = index(of: name).flatMap({ passage(at: $0) }) else { return [] }
        let timed = passage.shown
        let origin = passage.origin
        return timed.content.beat.scene.events(passage.moment(at: nil).stage)
            .map { event in
                var event = event
                event.at += origin
                return event
            }
            .filter { timed.lifetime.contains($0.at) }
            .sorted { $0.at < $1.at }
    }

    public func happened(_ what: some Hashable & Sendable, in name: Swift.String) -> [Rational] {
        events(in: name).filter { $0.names(what) }.map({ $0.at })
    }

    public func turned(by way: Story.Transition.Way) -> [Rational] {
        var turned: [Rational] = []
        var coming: Story.Transition.Way?
        for timed in beats.layers {
            if coming == way, !timed.content.beat.continues { turned.append(timed.lifetime.lowerBound) }
            coming = timed.content.beat.leaves
        }
        return turned
    }
}
