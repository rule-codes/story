#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Rate
    import Rational
    import Signal
    import Story
    import Story_Sound
    import Tempo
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

        // CEILING: The cues, the run of beats that share a theme, and the cues as they are cut to their motifs.
        @Test
        func `Story cues of a theme that two beats share`() throws {
            let one: Rational = 1
            let beats = ["a", "b"].map { Story.Beat<Int, Int>($0, scene: 1, theme: 1) }
            let schedule = Story.Schedule<Int, Int>(
                Story.Screenplay(tempo: try Tempo(minute: 60), beats: beats),
                starts: [0, 4],
                lines: [],
                end: 8
            )
            let motifs = [1: Story.Motif(.restarts(from: one), duration: 60)]
            Self.record("Story.Schedule.cues(_:)", expected: 12) { Benchmark.consume(schedule.cues(motifs)) }
        }
    }
#endif
