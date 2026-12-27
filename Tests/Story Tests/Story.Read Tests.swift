import Ordinal
import Rational
import Story
import Testing
import Transcript

#if Sound
    import Rate
    import Signal
    import Story_Sound
#endif

@Suite
struct `Story.Read Tests` {
    @Test
    func `a paragraph nothing is read in starts and ends where the read does`() {
        let read = Story.Read([[]])
        #expect(read.start(of: 0) == 0)
        #expect(read.end(of: 0) == 0)
        #expect(Story.Read([], lead: 2, air: [3]).length == 2)
    }

    @Test(arguments: [2, Ordinal(UInt.max)])
    func `a paragraph the read does not have has no start, end or cut, and all the air comes before it`(paragraph: Ordinal) {
        let read = Story.Read(
            [
                [Transcript.Word("a", over: 1..<2)],
                [Transcript.Word("b", over: 4..<5)],
            ],
            lead: 2,
            air: [4, 3]
        )
        #expect([read.cut(before: 0), read.cut(before: 1)] == [0, 3])
        #expect(read.laid.map(\.from) == [0, 3])
        #expect(read.laid.map(\.until) == [3, nil])
        #expect(read.shift(of: 1) == 6)
        #expect(read.shift(of: paragraph) == 9)
        #expect(read.start(of: paragraph) == nil)
        #expect(read.end(of: paragraph) == nil)
        #expect(read.cut(before: paragraph) == nil)
        #expect(read.instant(.start(paragraph)) == nil)
        #expect(read.instant(.after("b", in: 1, occurrence: paragraph)) == nil)
    }

    #if Sound
        @Test
        func `the air after a paragraph is silence in the voice as read`() throws {
            let rate = try Rate(16_000)
            let take = try Signal<Float>(rate: rate, channels: [[Float](repeating: 0.5, count: 32_000)])
            let read = Story.Read(
                [
                    [Transcript.Word("a", over: 0.2..<0.6)],
                    [Transcript.Word("b", over: 1.2..<1.6)],
                ],
                air: [1]
            )
            let spoken = try read.spoken(take, length: read.length)
            let samples = try spoken.channel(0)
            #expect(samples.count == Int(Story.seconds(read.length) * 16_000))
            #expect(samples[8_000] != 0)
            #expect(samples[22_000] == 0)
            #expect(samples[36_000] != 0)
        }
    #endif
}
