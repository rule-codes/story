#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Rate
    import Rational
    import Signal
    import Story
    import Story_Sound
    import Tempo
    import Testing

    extension Allocations {
        // CEILING: The signals the call returns and the passes swift-sound and swift-signal make over them to
        // lay, measure and mix them.
        @Test
        func `Story schedules mix their sound`() throws {
            let samples: [Float] = (0..<4000).map { $0 % 16 < 8 ? 0.25 : -0.25 }
            let rate = try Rate(Rational(4000))
            let take = try Signal<Float>(rate: rate, channels: 1, samples: samples)
            let stereo = try Signal<Float>(rate: rate, channels: [samples, samples])
            let schedule = Story.Schedule<Int, Int>(
                Story.Screenplay(tempo: try Tempo(minute: 60), beats: [Story.Beat<Int, Int>("a", scene: 1, theme: 1)]),
                starts: [0],
                lines: [],
                end: 1
            )
            let tracks = [1: stereo]
            let motifs = [1: Story.Motif(.restarts(from: .zero), duration: 60)]
            Self.record("Story.Schedule.mix(_:motifs:voice:loudness:)", expected: 181) {
                do { Benchmark.consume(try schedule.mix(tracks, motifs: motifs, voice: take)) } catch {}
            }
            Self.record("Story.Schedule.ducking(_:motifs:voice:)", expected: 95) {
                do { Benchmark.consume(try schedule.ducking(tracks, motifs: motifs, voice: take)) } catch {}
            }
            Self.record("Story.Schedule.spoken(_:)", expected: 5) {
                do { Benchmark.consume(try schedule.spoken(take)) } catch {}
            }
            Self.record("Story.Schedule.mix(music:effects:voice:speech:loudness:room:fade:)", expected: 139) {
                do { Benchmark.consume(try schedule.mix(music: stereo, effects: stereo, voice: take)) } catch {}
            }
            Self.record("Story.Schedule.mix(music:effects:said:speech:loudness:room:fade:)", expected: 187) {
                do { Benchmark.consume(try schedule.mix(music: stereo, effects: stereo, said: stereo)) } catch {}
            }
            Self.record("Story.Schedule.ducking(music:said:speech:)", expected: 82) {
                do { Benchmark.consume(try schedule.ducking(music: stereo, said: stereo)) } catch {}
            }
            Self.record("Story.Schedule.apart(music:effects:said:speech:)", expected: 93) {
                do { Benchmark.consume(try schedule.apart(music: stereo, effects: stereo, said: stereo)) } catch {}
            }
        }
    }
#endif
