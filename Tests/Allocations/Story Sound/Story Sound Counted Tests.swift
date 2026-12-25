#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Rate
    import Rational
    import Signal
    import Story
    import Story_Sound
    import Testing
    import Transcript

    extension Allocations {
        // CEILING: The paragraphs as they are laid, a cue for each, the take the cues are found in, and the
        // signal swift-sound lays them into with what its fades and its mixing take.
        @Test
        func `Story reading lays its paragraphs into one signal`() throws {
            let one: Rational = 1
            let take = try Signal<Float>(rate: try Rate(one), channels: 1, samples: [1.5])
            let read = Story.Read([[Transcript.Word("a", over: one..<one)]])
            Self.record("Story.Read.spoken(_:length:)", expected: 13) {
                do throws(Signal<Float>.Error) {
                    Benchmark.consume(try read.spoken(take, length: one))
                } catch {
                    Issue.record(error)
                }
            }
        }
    }
#endif
