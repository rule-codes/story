import Ordinal
import Rate
import Rational
import Standard_Library_Extensions
import Timeline

extension Story.Schedule {

    struct Passage {
        let layers: [Timeline.Layer<Timed>]
        let position: Int
        let last: Int
        let shown: Timeline.Layer<Timed>
        let opening: Timeline.Layer<Timed>
        let closing: Timeline.Layer<Timed>
        let coming: Timeline.Layer<Timed>?
        let beats: ArraySlice<Timeline.Layer<Timed>>

        init?(_ layers: [Timeline.Layer<Timed>], at position: Int) {
            guard let shown = layers.element(at: position) else { return nil }
            var opening = shown
            var closing = shown
            var last = position
            var before = layers.prefix(Swift.max(0, position))
            var after = layers.dropFirst(Swift.max(0, position)).dropFirst()
            while opening.content.beat.continues, let earlier = before.popLast() {
                opening = earlier
            }
            while let later = after.first, later.content.beat.continues {
                closing = later
                last = after.startIndex
                after = after.dropFirst()
            }
            self.layers = layers
            self.position = position
            self.last = last
            self.shown = shown
            self.opening = opening
            self.closing = closing
            self.coming = before.last
            self.beats = layers.dropFirst(before.count).dropLast(after.count)
        }
    }

    func passage(at index: Ordinal) -> Passage? {
        Int(exactly: index).flatMap { Passage(beats.layers, at: $0) }
    }
}

extension Story.Schedule.Passage {

    var range: ClosedRange<Ordinal> {
        let first = Ordinal(UInt(clamping: beats.startIndex))
        return first...Swift.max(first, Ordinal(UInt(clamping: last)))
    }

    var previous: Self? { layers.indices.prefix(Swift.max(0, position)).last.flatMap { Self(layers, at: $0) } }

    var origin: Rational { opening.lifetime.lowerBound }

    func stage(at age: Rational?) -> Story.Stage {
        let origin = origin
        return Story.Stage(
            clock: age.map { .at(shown.lifetime.lowerBound + $0 - origin) } ?? .still,
            length: closing.content.beat.rests ? nil : closing.lifetime.upperBound - origin,
            lines: beats.flatMap { beat in beat.content.lines.layers.map { $0.shifted(by: -origin).lifetime } },
            starts: beats.map { $0.lifetime.lowerBound - origin },
            entry: coming?.content.beat.way ?? .drains,
            exit: closing.content.beat.way ?? .drains
        )
    }

    func last(at rate: Rate) -> Rational? {
        let frames = rate.index(at: shown.lifetime.upperBound) - rate.index(at: shown.lifetime.lowerBound)
        return frames > .zero ? rate.start(of: frames - .one) : nil
    }
}
