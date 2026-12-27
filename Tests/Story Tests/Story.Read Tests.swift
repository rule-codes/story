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
    }

    #if Sound
        @Test
        func `the air after a paragraph is silence in the voice as read`() throws {
            let rate = try Rate(16_000)
            let take = try Signal<Float>(rate: rate, channels: [[Float](repeating: 0.5, count: 32_000)])
            let read = Story.Read(
                [
                    [Transcript.Word("a", over: Story.instant(0.2)..<Story.instant(0.6))],
                    [Transcript.Word("b", over: Story.instant(1.2)..<Story.instant(1.6))],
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
