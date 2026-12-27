#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Rate
    import Signal
    import Rational
    import Story
    import Story_Command
    import Testing
    import Transcript

    extension Allocations {
        private static func signal() throws -> Signal<Float> {
            try Signal<Float>(rate: try Rate(Rational(1)), channels: 1, samples: [1.5])
        }

        @Test
        func `Story Command hearing holds its closure`() {
            let transcript = Transcript([])
            Self.record("Story.Command.Hearing.init(_:)", expected: 1) {
                Benchmark.consume(Story.Command.Hearing { _, _ in transcript })
            }
        }

        // CEILING: The two alignments are swift-transcript's, and the report is the result.
        @Test
        func `Story Command words lost in a mix`() {
            let script = Transcript.Script("a")
            let one: Rational = 1
            let transcript = Transcript([Transcript.Word("a", over: one..<one)])
            Self.record("Story.Command.lost(_:clear:mixed:)", expected: 18) {
                Benchmark.consume(Story.Command.lost(script, clear: transcript, mixed: transcript))
            }
        }

        // CEILING: The value holds a closure for each sound it was given, and each closure holds that one.
        @Test
        func `Story Command sounding holds its closures`() {
            Self.record("Story.Command.Sounding.init(mix:ducked:apart:effects:)", expected: 3) {
                Benchmark.consume(
                    Story.Command.Sounding<Int>(
                        mix: { _ in try Self.signal() },
                        ducked: { _ in (open: try Self.signal(), ducked: try Self.signal()) },
                        apart: { _ in (voice: try Self.signal(), under: try Self.signal()) }
                    )
                )
            }
        }

        // CEILING: All are swift-signal's, which filters both signals to the speech band and takes the
        // level of each window before it compares them.
        @Test
        func `Story Command level of a voice over music`() throws {
            let signal = try Self.signal()
            Self.record("Story.Command.level(of:over:)", expected: 27) {
                do { Benchmark.consume(try Story.Command.level(of: signal, over: signal)) } catch {}
            }
        }

        // CEILING: The effects' channels and their middle, the power of each window of the middle, of each
        // channel and of the voice, and the lines of the report.
        @Test
        func `Story Command effects under a voice`() throws {
            let signal = try Self.signal()
            Self.record("Story.Command.effects(_:under:apart:)", expected: 18) {
                do { Benchmark.consume(try Story.Command.effects(signal, under: signal)) } catch {}
            }
        }
    }
#endif
