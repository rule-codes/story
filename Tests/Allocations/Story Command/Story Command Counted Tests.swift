#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Rational
    import Story
    import Story_Command
    import Testing
    import Transcript

    extension Allocations {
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
    }
#endif
