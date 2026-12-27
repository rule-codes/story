public import Cardinal
public import Motion
public import Motion_Reel
public import Ordinal
public import Rate
public import Rational
import Standard_Library_Extensions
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

    public subscript(index: Ordinal) -> Timeline.Layer<Timed>? {
        guard let position = Int(exactly: index), position < beats.layers.count else { return nil }
        return beats.layers[position]
    }

    public func index(of name: Swift.String) -> Ordinal? {
        beats.layers.firstIndex { $0.content.beat.name == name }.map { Ordinal(UInt(clamping: $0)) }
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
            var lines: [Timeline.Layer<Line>] = []
            var card: [[Swift.String]] = []
            var cursor = start + Self.lead
            var previous: Range<Rational>?
            var offset: Rational = .zero
            for (index, words) in all.enumerated() where beat.lines?.contains(index) ?? true {
                guard let span = spans.element(at: index), let take = span else {
                    card.append(words)
                    continue
                }
                let line = Line(take: take, words: words)
                if let held = previous, take.lowerBound - held.upperBound < Self.joined {
                    lines.append(Timeline.Layer(line, over: Story.Spans.from(take.lowerBound + offset, to: take.upperBound + offset)))
                } else {
                    let landed = lines.isEmpty ? landing(after: cursor) : tempo.landing(from: cursor)
                    offset = landed - take.lowerBound
                    lines.append(Timeline.Layer(line, over: Story.Spans.from(landed, to: take.upperBound + offset)))
                }
                cursor = take.upperBound + offset + Self.gap
                previous = take
            }
            let spoken = lines.last?.lifetime.upperBound ?? start + tempo.bar
            let lifetime = Story.Spans.from(start, to: Swift.max(spoken, landing(after: spoken + Self.tail) + beat.hold * tempo.bar))
            timed.append(Timeline.Layer(Timed(beat: beat, lines: Timeline.Stack(lines), card: card), over: lifetime))
            start = lifetime.upperBound
        }
        self.init(beats: Timeline.Stack(timed), tempo: tempo)
    }

    public init(
        _ script: Story.Screenplay<Scene, Theme>,
        starts: [Rational],
        lines: [[Range<Rational>]],
        end: Rational
    ) {
        var starts = starts[...]
        var lines = lines[...]
        let timed = script.beats.map { beat in
            let start = starts.popFirst() ?? end
            let next = starts.first ?? end
            let heard = lines.popFirst() ?? []
            return Timeline.Layer(
                Timed(beat: beat, lines: Timeline.Stack(heard.map { Timeline.Layer(Line(take: nil, words: []), over: $0) }), card: []),
                over: Story.Spans.from(start, to: next)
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
        let before = Story.Spans.before
        let after = Story.Spans.after
        let least = Story.Spans.least
        let lines = beats.layers.flatMap { timed in
            timed.content.lines.layers.compactMap { line in
                line.content.take.map { Utterance(take: $0, at: line.lifetime.lowerBound) }
            }
        }
        var following = lines[...]
        return lines.map { line in
            following = following.dropFirst()
            let from = line.take.lowerBound - before
            var until = line.take.upperBound + after
            if let next = following.first, next.take.lowerBound > line.take.lowerBound {
                until = Swift.min(until, next.take.lowerBound - before)
            }
            return Utterance(take: Story.Spans.from(from, to: Swift.max(from + least, until)), at: line.at - before)
        }
    }

    public func passage(of index: Ordinal) -> ClosedRange<Ordinal>? {
        passage(at: index)?.range
    }

    public func stage(_ index: Ordinal, at age: Rational?) -> Story.Stage? {
        passage(at: index)?.stage(at: age)
    }

    public func last(_ index: Ordinal, at rate: Rate) -> Rational? {
        guard let position = Int(exactly: index), position < beats.layers.count else { return nil }
        return Self.last(of: beats.layers[position].lifetime, at: rate)
    }

    static func last(of shown: Range<Rational>, at rate: Rate) -> Rational? {
        let frames = rate.index(at: shown.upperBound) - rate.index(at: shown.lowerBound)
        return frames > .zero ? rate.start(of: frames - .one) : nil
    }

    public func proofs(rate: Rate, every step: Cardinal = 18) -> [Swift.String: Motion.Reel<Swift.String>.Proof] {
        var proofs: [Swift.String: Motion.Reel<Swift.String>.Proof] = [:]
        for timed in beats.snapped(to: rate).layers {
            let frames = rate.index(at: timed.lifetime.upperBound) - rate.index(at: timed.lifetime.lowerBound)
            let count = 0..<frames.clamped(UInt.self)
            proofs[timed.content.beat.name] = Motion.Reel<Swift.String>.Proof(
                sheets: [
                    .init("beat", frames: stride(from: 0, to: count.upperBound, by: Swift.max(1, Int(exactly: step) ?? .max)).map { Ordinal($0) }, columns: 5),
                    .init("first", frames: count.prefix(30).map { Ordinal($0) }, columns: 6),
                ]
            )
        }
        return proofs
    }
}

extension Story.Schedule {
    public func said(_ key: Swift.String, line: Ordinal) -> Range<Rational>? {
        guard let position = Int(exactly: line) else { return nil }
        for timed in beats.layers where timed.content.beat.words == key {
            let first = Swift.max(0, timed.content.beat.lines?.lowerBound ?? 0)
            let lines = timed.content.lines.layers
            guard position >= first, position - first < lines.count else { continue }
            return lines[position - first].lifetime
        }
        return nil
    }
}

extension Story.Schedule: Swift.Equatable where Scene: Swift.Equatable, Theme: Swift.Equatable {}
extension Story.Schedule: Swift.Hashable where Scene: Swift.Hashable, Theme: Swift.Hashable {}
