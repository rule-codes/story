#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Motion
    import Ordinal
    import Picture
    import Rational
    import Story
    import Tempo
    import Testing

    extension Allocations {
        // CEILING: What is asked of one beat holds the beats of its passage, and its lines and starts from there.
        @Test
        func `Story schedules answer for one of their beats`() throws(Rate.Error) {
            struct Blank: Story.Place {
                enum Turn: Hashable, Sendable {
                    case goes
                }

                func making(over: [Picture.Element]) -> Picture.Making { Picture.Making { _ in Picture(over) } }
            }
            let screenplay = Story.Screenplay<Story.Scene, Int>(
                tempo: try Tempo(minute: 60),
                beats: [
                    Story.Beat("a", in: Blank(), opening: .wide, lines: { Story.Line(.goes, .near) }),
                    Story.Beat("b", in: Blank(), opening: .near, lines: { Story.Line(.goes, .wide) }).continued(),
                ]
            )
            let schedule = Story.Schedule(screenplay, starts: [0, 4], lines: [[1..<2], [5..<6]], end: 8)
            let index: Ordinal = 1
            let age: Rational? = 1
            let rate = Motion.Format.wide.rate
            Self.record("Story.Schedule.subscript(_:)", expected: 0) { Benchmark.consume(schedule[index]) }
            Self.record("Story.Schedule.passage(of:)", expected: 0) { Benchmark.consume(schedule.passage(of: index)) }
            Self.record("Story.Schedule.stage(_:at:)", expected: 2) { Benchmark.consume(schedule.stage(index, at: age)) }
            Self.record("Story.Schedule.moment(_:at:)", expected: 12) { Benchmark.consume(schedule.moment(index, at: age)) }
            Self.record("Story.Schedule.last(_:at:)", expected: 0) { Benchmark.consume(schedule.last(index, at: rate)) }
            Self.record("Story.Schedule.voice()", expected: 4) { Benchmark.consume(schedule.voice()) }
            Self.record("Story.Schedule.proofs(rate:every:)", expected: 11) { Benchmark.consume(schedule.proofs(rate: rate)) }
            Self.record("Story.Schedule.events(in:)", expected: 14) { Benchmark.consume(schedule.events(in: "b")) }
            Self.record("Story.Schedule.turned(by:)", expected: 0) { Benchmark.consume(schedule.turned(by: .drains)) }
            Self.record("Story.Schedule.said(_:line:)", expected: 0) { Benchmark.consume(schedule.said("b", line: 0)) }
        }
    }
#endif
