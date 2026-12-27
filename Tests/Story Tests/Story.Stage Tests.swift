import Ordinal
import Story
import Testing

@Suite
struct `Story.Stage Tests` {
    @Test
    func `a beat starts where the passage says, and past the last one the passage ends`() {
        let stage = Story.Stage(clock: .still, length: 10, starts: [0, 4])
        #expect(stage.beat(1) == 4)
        #expect(stage.beat(2) == 10)
        #expect(stage.beat(Ordinal(UInt.max)) == 10)
    }

    @Test
    func `a rested passage sinks a rest after its last line, and no sooner than its fade`() {
        let spoken = Story.Stage(clock: .still, length: 10, lines: [1..<9])
        #expect(spoken.spoken == 9)
        #expect(Story.Stage(clock: .still, length: 10).spoken == 0)
        #expect(spoken.sink(Story.Transition.page.rested(0.22)) == 9.22)
        #expect(spoken.sink(Story.Transition.page.rested(0.1)) == 9.2)
        let endless = Story.Stage(clock: .still, length: nil, lines: [1..<9])
        #expect(endless.sink(.page) == nil && endless.draining(.calm) == Story.Transition.calm.draining)
    }

    @Test
    func `a passage pushes in over its length, and one with no end over ten seconds`() {
        func push(at instant: Rational, length: Rational?) -> Double { Story.Stage(clock: .at(instant), length: length).push }
        #expect(push(at: 4, length: 4) == 1 && push(at: 4, length: 8) < 1)
        #expect(push(at: 0, length: nil) == 0 && push(at: 10, length: nil) == 1 && push(at: 9, length: nil) < 1)
        #expect(Story.Stage.still.push == 1 && Story.Stage.still.eased(.glide, from: 5, over: 1) == 1)
    }

    @Test
    func `a sway swings with the clock and rests in a still`() {
        let stage = Story.Stage(clock: .at(1), length: 10)
        #expect(stage.sway(rate: 0, phase: 0) == 0)
        #expect(stage.sway(rate: Double.pi / 2) == 1)
        #expect(stage.clock.sway(rate: Double.pi / 2) == 1)
        #expect(Story.Stage.still.sway(rate: 2, phase: 1) == 0)
    }
}
