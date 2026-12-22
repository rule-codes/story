#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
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
    }
#endif
