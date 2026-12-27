import Ordinal
import Rational
import Timeline

extension Story.Schedule {

    struct Passage {
        let layers: [Timeline.Layer<Timed>]
        let first: Int
        let position: Int
        let last: Int

        init?(_ layers: [Timeline.Layer<Timed>], at position: Int) {
            guard position >= 0, position < layers.count else { return nil }
            var first = position
            while first > 0, layers[first].content.beat.continues { first -= 1 }
            var last = position
            while last + 1 < layers.count, layers[last + 1].content.beat.continues { last += 1 }
            self.layers = layers
            self.first = first
            self.position = position
            self.last = last
        }
    }

    func passage(at index: Ordinal) -> Passage? {
        guard let position = Int(exactly: index) else { return nil }
        return Passage(beats.layers, at: position)
    }
}

extension Story.Schedule.Passage {

    var shown: Timeline.Layer<Story.Schedule<Scene, Theme>.Timed> { layers[position] }

    var opening: Timeline.Layer<Story.Schedule<Scene, Theme>.Timed> { layers[first] }

    var closing: Timeline.Layer<Story.Schedule<Scene, Theme>.Timed> { layers[last] }

    var coming: Timeline.Layer<Story.Schedule<Scene, Theme>.Timed>? { first > 0 ? layers[first - 1] : nil }

    var beats: ArraySlice<Timeline.Layer<Story.Schedule<Scene, Theme>.Timed>> { layers[first...last] }

    var previous: Self? { layers.indices.prefix(Swift.max(0, position)).last.flatMap { Self(layers, at: $0) } }

    var range: ClosedRange<Ordinal> {
        let start = Ordinal(UInt(clamping: first))
        return start...Swift.max(start, Ordinal(UInt(clamping: last)))
    }

    var origin: Rational { opening.lifetime.lowerBound }

    func stage(at age: Rational?) -> Story.Stage {
        let origin = origin
        let beats = beats
        var lines: [Range<Rational>] = []
        var starts: [Rational] = []
        starts.reserveCapacity(beats.count)
        lines.reserveCapacity(beats.count)
        for beat in beats {
            starts.append(beat.lifetime.lowerBound - origin)
            for line in beat.content.lines.layers { lines.append(Story.Spans.from(line.lifetime.lowerBound - origin, to: line.lifetime.upperBound - origin)) }
        }
        return Story.Stage(
            clock: age.map { .at(shown.lifetime.lowerBound + $0 - origin) } ?? .still,
            length: closing.content.beat.rests ? nil : closing.lifetime.upperBound - origin,
            lines: lines,
            starts: starts,
            entry: coming?.content.beat.way ?? .drains,
            exit: closing.content.beat.way ?? .drains
        )
    }
}
