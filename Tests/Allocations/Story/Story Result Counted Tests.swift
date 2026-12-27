#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Film
    import IETF_RFC_5646
    import ISO_14496_22
    import Motion
    import Picture
    import Rational
    import Story
    import Tempo
    import Testing
    import Transcript

    extension Allocations {
        @Test
        func `Story calls whose result holds what they allocate`() {
            let progress = 1.5
            Self.record("Story.Transition.Wash.front(_:on:)", expected: 1) {
                Benchmark.consume(Story.Transition.Wash.front(progress, on: .wide))
            }
            let proof = Story.Proof(name: "a", format: .wide, length: 1) { _ in Picture.empty }
            let proofs = [proof]
            let ground = Picture.Color.black
            let face = ISO.`14496`.`22`.FontFile(
                data: [],
                head: ISO.`14496`.`22`.HeadTable(),
                hhea: ISO.`14496`.`22`.HheaTable(ascender: 1, descender: 1, lineGap: 1, advanceWidthMax: 1, numberOfHMetrics: 1),
                hmtx: ISO.`14496`.`22`.HmtxTable(hMetrics: [], leftSideBearings: [], numberOfHMetrics: 1),
                maxp: ISO.`14496`.`22`.MaxpTable(numGlyphs: 1),
                cmap: ISO.`14496`.`22`.CmapTable(version: 1, encodingRecords: [], unicodeMapping: [:]),
                name: ISO.`14496`.`22`.NameTable(format: 1, nameRecords: [], strings: [:]),
                post: ISO.`14496`.`22`.PostTable(
                    version: ISO.`14496`.`22`.Fixed(integer: 1, fraction: 1),
                    italicAngle: 1,
                    underlinePosition: 1,
                    underlineThickness: 1,
                    isFixedPitch: true
                )
            )
            Self.record("Story.Proof.film(over:face:)", expected: 2) {
                Benchmark.consume(proof.film(over: ground, face: face))
            }
            Self.record("Story.Proof.sheet(_:on:over:face:ink:named:columns:)", expected: 7) {
                Benchmark.consume(Story.Proof.sheet(proofs, over: ground, face: face, ink: ground))
            }
        }

        // CEILING: Each result holds what these allocate: the reveal its seeds, a picture its elements and
        // their layers, the words their order and table, a line its words.
        @Test
        func `Story pictures and words hold what they allocate`() {
            let progress = 1.5
            let centre = Picture.Plane.Point<2>([0, 0])
            let language = IETF.RFC.`5646`.Tag.aa
            let entries: KeyValuePairs<Swift.String, Swift.String> = ["a": "a"]
            let words = Story.Words(language, entries)
            Self.record("Story.Transition.Gather.pool(_:around:on:)", expected: 1) {
                Benchmark.consume(Story.Transition.Gather.pool(progress, around: centre, on: .wide))
            }
            Self.record("Story.Transition.Gather.picture(of:on:at:around:on:lettering:words:)", expected: 32) {
                Benchmark.consume(Story.Transition.Gather.picture(of: .empty, on: .empty, at: progress, around: centre, on: .wide))
            }
            Self.record("Story.Transition.Wash.picture(of:over:at:on:words:leaving:)", expected: 32) {
                Benchmark.consume(Story.Transition.Wash.picture(of: .empty, over: .empty, at: progress, on: .wide))
            }
            Self.record("Story.Words.init(_:_:)", expected: 2) { Benchmark.consume(Story.Words(language, entries)) }
            Self.record("Story.Words.lines(_:)", expected: 2) { Benchmark.consume(words.lines("a")) }
        }

        // CEILING: Beside the result and the lines of its one spoken key, the keys already taken are a set.
        @Test
        func `Story script of words takes each key once`() {
            let words = Story.Words(IETF.RFC.`5646`.Tag.aa, ["a": "a"])
            let keys = ["a", "b"]
            Self.record("Story.Words.script(_:)", expected: 4) { Benchmark.consume(words.script(keys)) }
        }

        // CEILING: The alignment of the script to the transcript is swift-transcript's, and the lines are
        // gathered by paragraph and line before they are laid out by key.
        @Test
        func `Story voice heard in a transcript`() {
            let script: [(key: Int, lines: [[Swift.String]])] = [(key: 1, lines: [["a"]])]
            let one: Rational = 1
            let transcript = Transcript([Transcript.Word("a", over: one..<one)])
            Self.record("Story.Voice.init(_:heard:)", expected: 20) {
                Benchmark.consume(Story.Voice<Int>(script, heard: transcript))
            }
        }

        // CEILING: The one allocation is the array of the one act the screenplay holds.
        @Test
        func `Story screenplay of beats holds its act`() throws(Rate.Error) {
            let tempo = try Tempo(minute: 60)
            let beats = [Story.Beat<Int, Int>("a", scene: 1, theme: 1)]
            Self.record("Story.Screenplay.init(tempo:beats:)", expected: 1) {
                Benchmark.consume(Story.Screenplay<Int, Int>(tempo: tempo, beats: beats))
            }
        }

        // CEILING: The schedule holds the timed beats and each beat's lines, and the standard library's map
        // over these generic types allocates for the elements it reads. With words, the key's lines and
        // words are read from its text as well.
        @Test
        func `Story schedules hold their beats and lines`() throws(Rate.Error) {
            let one: Rational = 1
            let beat = Story.Beat<Int, Int>("a", scene: 1, theme: 1)
            let screenplay = Story.Screenplay<Int, Int>(tempo: try Tempo(minute: 60), beats: [beat])
            let words = Story.Words(IETF.RFC.`5646`.Tag.aa, ["a": "a"])
            let voice = Story.Voice<Swift.String>(["a": [one..<one]])
            let starts = [one]
            let lines = [[one..<one]]
            Self.record("Story.Schedule.init(_:words:voice:)", expected: 5) {
                Benchmark.consume(Story.Schedule<Int, Int>(screenplay, words: words, voice: voice))
            }
            Self.record("Story.Schedule.init(_:starts:lines:end:)", expected: 4) {
                Benchmark.consume(Story.Schedule<Int, Int>(screenplay, starts: starts, lines: lines, end: one))
            }
        }
    }
#endif
