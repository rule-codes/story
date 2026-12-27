import Signal
import Story
import Testing

@Suite
struct `Story.Mood Tests` {
    @Test
    func `a darker mood plays softer`() {
        #expect(([.bright, .warm, .quiet, .dark] as [Story.Mood]).map(\.gain) == [1, 0.8, 0.55, 0.1])
    }
}
