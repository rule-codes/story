#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Ordinal
    import Rational
    import Story
    import Testing

    extension Allocations {
        @Test
        func `Story builders that join arrays`() {
            let beat = Story.Beat<Int, Int>("a", scene: 1, theme: 1)
            let act = Story.Act<Int, Int>("a", beats: [beat])
            let line = Story.Line<Int>()
            let acts = Story.Acts<Int>()
            let actRows = [[act]]
            let actRow = [act]
            let actsRow = [acts]
            let beatRows = [[beat]]
            let beatRow = [beat]
            let lineRows = [[line]]
            let lineRow = [line]
            Self.record("Story.Act.Builder.buildArray(_:)", expected: 2) {
                Benchmark.consume(Story.Act<Int, Int>.Builder.buildArray(actRows))
            }
            Self.record("Story.Act.Builder.buildBlock(_:)", expected: 3) {
                Benchmark.consume(Story.Act<Int, Int>.Builder.buildBlock(actRow))
            }
            Self.record("Story.Acts.Builder.buildArray(_:)", expected: 1) {
                Benchmark.consume(Story.Acts<Int>.Builder.buildArray(actsRow))
            }
            Self.record("Story.Acts.Builder.buildBlock(_:)", expected: 4) {
                Benchmark.consume(Story.Acts<Int>.Builder.buildBlock(acts))
            }
            Self.record("Story.Beat.Builder.buildArray(_:)", expected: 2) {
                Benchmark.consume(Story.Beat<Int, Int>.Builder.buildArray(beatRows))
            }
            Self.record("Story.Beat.Builder.buildBlock(_:)", expected: 3) {
                Benchmark.consume(Story.Beat<Int, Int>.Builder.buildBlock(beatRow))
            }
            Self.record("Story.Line.Builder.buildArray(_:)", expected: 2) {
                Benchmark.consume(Story.Line<Int>.Builder.buildArray(lineRows))
            }
            Self.record("Story.Line.Builder.buildBlock(_:)", expected: 3) {
                Benchmark.consume(Story.Line<Int>.Builder.buildBlock(lineRow))
            }
        }

        @Test
        func `Story anchors and beats with a zero delay or hold`() {
            let first: Ordinal = 1
            let anchor = Story.Anchor(paragraph: first)
            Self.record("Story.Anchor.after(_:in:occurrence:delay:)", expected: 1) {
                Benchmark.consume(Story.Anchor.after("a", in: first))
            }
            Self.record("Story.Anchor.description", expected: 2) { Benchmark.consume(anchor.description) }
            Self.record("Story.Anchor.end(_:delay:)", expected: 1) { Benchmark.consume(Story.Anchor.end(first)) }
            Self.record("Story.Anchor.film(_:)", expected: 1) { Benchmark.consume(Story.Anchor.film()) }
            Self.record("Story.Anchor.init(mark:paragraph:word:occurrence:before:delay:)", expected: 1) {
                Benchmark.consume(Story.Anchor(paragraph: first))
            }
            Self.record("Story.Anchor.mark(_:delay:)", expected: 1) { Benchmark.consume(Story.Anchor.mark("a")) }
            Self.record("Story.Anchor.start(_:delay:)", expected: 1) { Benchmark.consume(Story.Anchor.start(first)) }
            Self.record("Story.Beat.init(_:lines:name:scene:theme:mood:continuity:hold:ending:anchor:way:)", expected: 3) {
                Benchmark.consume(Story.Beat<Int, Int>("a", scene: 1, theme: 1))
            }
        }

        @Test
        func `Story stage and timing arithmetic on Rational`() {
            let one: Rational = 1
            let first: Ordinal = 1
            let stage = Story.Stage.still
            let length: Rational? = one
            let script: [(key: Int, lines: [[String]])] = [(key: 1, lines: [["a", "b"]])]
            let spans = [one..<one]
            Self.record("Story.Stage.cues(_:)", expected: 15) { Benchmark.consume(Story.Stage.cues(spans)) }
            Self.record("Story.Stage.draining(_:)", expected: 16) { Benchmark.consume(stage.draining(.page)) }
            Self.record("Story.Stage.init(clock:length:lines:starts:entry:exit:)", expected: 3) {
                Benchmark.consume(Story.Stage(clock: .still, length: length))
            }
            Self.record("Story.Stage.line(_:)", expected: 1) { Benchmark.consume(stage.line(first)) }
            Self.record("Story.Stage.lines(_:)", expected: 2) { Benchmark.consume(stage.lines(first...first)) }
            Self.record("Story.Stage.spoken", expected: 1) { Benchmark.consume(stage.spoken) }
            Self.record("Story.Stage.walk(from:over:between:and:pace:)", expected: 23) {
                Benchmark.consume(stage.walk(from: one, over: one, between: 1.5, and: 1.5))
            }
            Self.record("Story.Transition.Wash.progress(at:)", expected: 4) {
                Benchmark.consume(Story.Transition.Wash.progress(at: one))
            }
            Self.record("Story.Transition.draining", expected: 16) { Benchmark.consume(Story.Transition.page.draining) }
            Self.record("Story.Voice.init(estimating:)", expected: 82) {
                Benchmark.consume(Story.Voice<Int>(estimating: script))
            }
            Self.record("Story.instant(_:)", expected: 38) { Benchmark.consume(Story.instant(1.5)) }
        }
    }
#endif
