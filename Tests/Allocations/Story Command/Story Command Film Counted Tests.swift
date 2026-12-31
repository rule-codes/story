#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Film
    import Film_Command
    import IETF_RFC_5646
    import Picture
    import Rate
    import Rational
    import Signal
    import Story
    import Story_Command
    import Tempo
    import Testing
    import Titling
    import Transcript
    import Transcript_Heard

    extension Allocations {
        private struct Told: Story.Film {
            typealias Theme = Int

            let tempo: Tempo

            var words: Story.Words { Story.Words(.nl, ["one": "A b."]) }

            var body: some Story.Script<Int> {
                Story.Act<Story.Scene, Int>("act", beats: [])
            }
        }

        // CEILING: The film names a font that is not there, so `command` is counted to the error that says
        // so. The other results hold the film's schedule, voice or sounding closures.
        @Test
        func `Story Command calls of a film`() throws {
            let film = Told(tempo: try Tempo(minute: 60))
            let transcript = Transcript([])
            let heard = Transcript.Heard(transcript)
            let request = Film::Film.Command.Request()
            Self.record("Story.Film.command(_:over:face:subtitles:sound:hearing:)", expected: 17) {
                do {
                    Benchmark.consume(
                        try film.command(request, over: .black, face: "none.ttf") { font, _ in
                            Titling.Subtitle.Style(
                                ink: Picture.Ink(font: font, size: 40, color: .black),
                                measure: 1600,
                                leading: 1.2,
                                rows: 2,
                                least: 0.5,
                                opacity: 1,
                                rise: 8,
                                blur: (whole: 0, coming: 4),
                                blend: .normal,
                                ascent: 0.8,
                                band: nil
                            )
                        }
                    )
                } catch {}
            }
            Self.record("Story.Film.voice(_:words:)", expected: 10) { Benchmark.consume(film.voice(transcript)) }
            Self.record("Story.Film.schedule(heard:words:)", expected: 18) { Benchmark.consume(film.schedule(heard: transcript)) }
            Self.record("Story.Film.recorded(_:words:)", expected: 0) {
                do { Benchmark.consume(try film.recorded(heard)) } catch {}
            }
            Self.record("Story.Film.laid(_:words:)", expected: 18) {
                do { Benchmark.consume(try film.laid(heard)) } catch {}
            }
            Self.record("Story.Film.words(language:)", expected: 4) {
                do { Benchmark.consume(try film.words(language: "nl")) } catch {}
            }
            Self.record("Story.Film.sound(_:)", expected: 9) {
                Benchmark.consume(
                    film.sound { (_: Story.Schedule<Story.Scene, Int>, rate: Rate, _: Story.Command.Caching) throws(Signal<Float>.Error) in
                        let signal = try Signal<Float>(rate: rate, channels: 1, samples: [1.5])
                        return (music: signal, effects: signal)
                    }
                )
            }
            Self.record("Story.Film.sound(read:)", expected: 9) {
                Benchmark.consume(
                    film.sound(read: { (_: Story.Read, rate: Rate, _: Story.Command.Caching) throws(Signal<Float>.Error) in
                        let signal = try Signal<Float>(rate: rate, channels: 1, samples: [1.5])
                        return (music: signal, effects: signal)
                    })
                )
            }
        }

        // CEILING: The take is not there, so `heard` is counted to the error that says so: the two paths and
        // the reason.
        @Test
        func `Story Command hears a take that is not there`() async throws {
            let film = Told(tempo: try Tempo(minute: 60))
            let request = Film::Film.Command.Request(settings: ["heard=no-heard.json", "voice=no-voice.wav"])
            let hearing = Story.Command.Hearing { _, _ in Transcript([]) }
            await Self.record("Story.Film.heard(_:by:)", expected: 7) {
                do { Benchmark.consume(try await film.heard(request, by: hearing)) } catch {}
            }
        }
    }
#endif
