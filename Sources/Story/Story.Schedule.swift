public import Cardinal
public import Motion
public import Motion_Reel
public import Ordinal
public import Rate
public import Rational
public import Tempo
public import Timeline

extension Story {

    public struct Schedule<Scene: Sendable, Theme: Hashable & Sendable>: Sendable {
        public var beats: Timeline.Stack<Timed>
        public var tempo: Tempo

        public init(beats: Timeline.Stack<Timed>, tempo: Tempo) {
            self.beats = beats
            self.tempo = tempo
        }
    }
}

extension Story.Schedule {
    public static var lead: Rational { Story.Spans.lead }
    public static var gap: Rational { Story.Spans.gap }
    public static var tail: Rational { Story.Spans.tail }
    public static var tolerance: Rational { Story.Spans.tolerance }
    public static var joined: Rational { Story.Spans.joined }

    public var length: Rational { beats.span?.upperBound ?? .zero }

    public subscript(index: Ordinal) -> Timeline.Layer<Timed> {
        beats.layers[Int(bitPattern: index)]
    }

    public func index(of name: Swift.String) -> Ordinal? {
        beats.layers.firstIndex { $0.content.beat.name == name }.map { Ordinal(UInt($0)) }
    }

    public init(
        _ script: Story.Screenplay<Scene, Theme>,
        words: Story.Words,
        voice: Story.Voice<Swift.String>
    ) {
        let tempo = script.tempo
        func landing(after instant: Rational) -> Rational { tempo.landing(from: instant - Self.tolerance) }
        var timed: [Timeline.Layer<Timed>] = []
        var start: Rational = .zero
        for beat in script.beats {
            let all = words.lines(beat.words)
            let spans = voice.lines[beat.words] ?? []
            let chosen = beat.lines ?? all.indices
            var lines: [Timeline.Layer<Line>] = []
            var card: [[Swift.String]] = []
            var cursor = start + Self.lead
            var previous: Range<Rational>?
            var offset: Rational = .zero
            for index in chosen where all.indices.contains(index) {
                guard index < spans.count, let take = spans[index] else {
                    card.append(all[index])
                    continue
                }
                let line = Line(take: take, words: all[index])
                if let held = previous, take.lowerBound - held.upperBound < Self.joined {
                    lines.append(Timeline.Layer(line, over: (take.lowerBound + offset)..<(take.upperBound + offset)))
                } else {
                    let landed = lines.isEmpty ? landing(after: cursor) : tempo.landing(from: cursor)
                    offset = landed - take.lowerBound
                    lines.append(Timeline.Layer(line, over: landed..<(take.upperBound + offset)))
                }
                cursor = take.upperBound + offset + Self.gap
                previous = take
            }
            let spoken = lines.last?.lifetime.upperBound ?? start + tempo.bar
            let end = landing(after: spoken + Self.tail) + beat.hold * tempo.bar
            timed.append(Timeline.Layer(Timed(beat: beat, lines: Timeline.Stack(lines), card: card), over: start..<end))
            start = end
        }
        self.init(beats: Timeline.Stack(timed), tempo: tempo)
    }

    public init(
        _ script: Story.Screenplay<Scene, Theme>,
        starts: [Rational],
        lines: [[Range<Rational>]],
        end: Rational
    ) {
        let beats = script.beats
        let timed = beats.indices.map { index in
            let start = index < starts.count ? starts[index] : end
            let next = index + 1 < starts.count ? starts[index + 1] : end
            let heard = index < lines.count ? lines[index] : []
            return Timeline.Layer(
                Timed(beat: beats[index], lines: Timeline.Stack(heard.map { Timeline.Layer(Line(take: nil, words: []), over: $0) }), card: []),
                over: start..<Swift.max(start, next)
            )
        }
        self.init(beats: Timeline.Stack(timed), tempo: script.tempo)
    }
}

extension Story.Schedule {

    public func instant(read instant: Rational) -> Rational {
        let lines = voice()
        guard let first = lines.first else { return instant }
        let line = lines.last { $0.take.lowerBound <= instant } ?? first
        return line.at + (instant - line.take.lowerBound)
    }

    public func voice() -> [Utterance] {
        let before = Story.fraction(2, 25)
        let after = Story.fraction(1, 4)
        let least = Story.fraction(1, 10)
        let lines = beats.layers.flatMap { timed in
            timed.content.lines.layers.compactMap { line in
                line.content.take.map { Utterance(take: $0, at: line.lifetime.lowerBound) }
            }
        }
        return lines.indices.map { index in
            let take = lines[index].take
            let from = take.lowerBound - before
            var until = take.upperBound + after
            if index + 1 < lines.count, lines[index + 1].take.lowerBound > take.lowerBound {
                until = Swift.min(until, lines[index + 1].take.lowerBound - before)
            }
            return Utterance(take: from..<Swift.max(from + least, until), at: lines[index].at - before)
        }
    }

    public func passage(of index: Ordinal) -> ClosedRange<Ordinal> {
        let layers = beats.layers
        var first = Int(bitPattern: index)
        while first > 0, layers[first].content.beat.continues {
            first -= 1
        }
        var last = Int(bitPattern: index)
        while last + 1 < layers.count, layers[last + 1].content.beat.continues {
            last += 1
        }
        return Ordinal(UInt(first))...Ordinal(UInt(last))
    }

    public func stage(_ index: Ordinal, at age: Rational?) -> Story.Stage {
        let layers = beats.layers
        let range = passage(of: index)
        let first = Int(bitPattern: range.lowerBound)
        let last = Int(bitPattern: range.upperBound)
        let origin = layers[first].lifetime.lowerBound
        return Story.Stage(
            clock: age.map { .at(layers[Int(bitPattern: index)].lifetime.lowerBound + $0 - origin) } ?? .still,
            length: layers[last].content.beat.rests ? nil : layers[last].lifetime.upperBound - origin,
            lines: (first...last).flatMap { beat in
                layers[beat].content.lines.layers.map { ($0.lifetime.lowerBound - origin)..<($0.lifetime.upperBound - origin) }
            },
            starts: (first...last).map { layers[$0].lifetime.lowerBound - origin },
            entry: first > 0 ? layers[first - 1].content.beat.way ?? .drains : .drains,
            exit: layers[last].content.beat.way ?? .drains
        )
    }

    public func last(_ index: Ordinal, at rate: Rate) -> Rational? {
        let life = self[index].lifetime
        let frames = (rate.index(at: life.upperBound) - rate.index(at: life.lowerBound)).exactly(Int.self) ?? 0
        return frames > 0 ? rate.start(of: Integer(frames - 1)) : nil
    }

    public func proofs(rate: Rate, every step: Cardinal = 18) -> [Swift.String: Motion.Reel<Swift.String>.Proof] {
        var proofs: [Swift.String: Motion.Reel<Swift.String>.Proof] = [:]
        for timed in beats.snapped(to: rate).layers {
            let frames = rate.index(at: timed.lifetime.upperBound) - rate.index(at: timed.lifetime.lowerBound)
            let count = Swift.max(frames.exactly(Int.self) ?? 0, 0)
            proofs[timed.content.beat.name] = Motion.Reel<Swift.String>.Proof(
                sheets: [
                    .init("beat", frames: stride(from: 0, to: count, by: Swift.max(1, Int(bitPattern: step))).map { Ordinal(UInt($0)) }, columns: 5),
                    .init("first", frames: (0..<Swift.min(30, count)).map { Ordinal(UInt($0)) }, columns: 6),
                ]
            )
        }
        return proofs
    }
}

extension Story.Schedule {
    public func said(_ key: Swift.String, line: Ordinal) -> Range<Rational>? {
        let position = Int(bitPattern: line)
        for timed in beats.layers where timed.content.beat.words == key {
            let lines = timed.content.lines.layers
            let index = position - (timed.content.beat.lines?.lowerBound ?? 0)
            if lines.indices.contains(index) { return lines[index].lifetime }
        }
        return nil
    }
}

extension Story.Schedule: Swift.Equatable where Scene: Swift.Equatable, Theme: Swift.Equatable {}
extension Story.Schedule: Swift.Hashable where Scene: Swift.Hashable, Theme: Swift.Hashable {}
