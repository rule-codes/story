#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Film
    import ISO_14496_22
    import Motion
    import Picture
    import Rational
    import Story
    import Testing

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
            let face = ISO.`1449622`.FontFile(
                data: [],
                head: ISO.`1449622`.HeadTable(),
                hhea: ISO.`1449622`.HheaTable(ascender: 1, descender: 1, lineGap: 1, advanceWidthMax: 1, numberOfHMetrics: 1),
                hmtx: ISO.`1449622`.HmtxTable(hMetrics: [], leftSideBearings: [], numberOfHMetrics: 1),
                maxp: ISO.`1449622`.MaxpTable(numGlyphs: 1),
                cmap: ISO.`1449622`.CmapTable(version: 1, encodingRecords: [], unicodeMapping: [:]),
                name: ISO.`1449622`.NameTable(format: 1, nameRecords: [], strings: [:]),
                post: ISO.`1449622`.PostTable(
                    version: ISO.`1449622`.Fixed(integer: 1, fraction: 1),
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
    }
#endif
