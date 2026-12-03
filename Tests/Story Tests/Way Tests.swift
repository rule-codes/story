import Dependencies
import Motion
import Ordinal
import Picture
import Rational
import Story
import Testing

@Suite
struct `Way Tests` {
    static let ways = Story.Transition.Way.allCases

    static func stage(_ seconds: Rational, entry: Story.Transition.Way = .drains, exit: Story.Transition.Way = .drains, lines: [Range<Rational>] = []) -> Story.Stage {
        Story.Stage(clock: .at(seconds), length: 10, lines: lines, entry: entry, exit: exit)
    }

    @Test
    func `a stage that names no way drains, as every stage did`() {
        let stage = Story.Stage(clock: .at(9.5), length: 10)
        #expect(stage.entry == .drains && stage.exit == .drains)
        #expect(stage.sink(.calm) == 10 - Story.Transition.calm.fade)
        #expect(stage.draining(.calm) == Story.Transition.calm.draining)
        #expect(stage.ink(.calm) < 1)
        #expect(stage.placed(width: 1920, .calm) != Story.Stage(clock: .at(5), length: 10).placed(width: 1920, .calm))
    }

    @Test
    func `a passage that is washed over is whole and at rest on its last frame`() {
        let last = Self.stage(9.97, exit: .washes)
        let middle = Self.stage(5, exit: .washes)
        for transition in [Story.Transition.page, .calm] {
            #expect(last.ink(transition) == 1)
            #expect(last.staying(transition) == 1)
            #expect(last.placed(width: 1920, transition) == middle.placed(width: 1920, transition))
        }
    }

    @Test
    func `the passage that follows comes in its place by every way but draining`() {
        for way in Self.ways {
            let first = Self.stage(0, entry: way).placed(width: 1920, .calm)
            let settled = Self.stage(5, entry: way).placed(width: 1920, .calm)
            #expect((first == settled) == !way.travels)
        }
    }

    @Test
    func `what is held is whole on the last frame and stands where the next passage opens`() {
        let last = Self.stage(9.97, exit: .holds)
        let first = Self.stage(0, entry: .holds)
        #expect(last.staying(.calm) == 1)
        #expect(last.ink(.calm) < 0.01)
        #expect(last.placed(width: 1920, .calm) == first.placed(width: 1920, .calm))
    }

    @Test
    func `in a passage that drains, what stays is whole while the rest goes, and a trace of it is there on the last frame`() {
        let transition = Story.Transition.calm
        #expect(Self.stage(9.5).staying(transition) == 1)
        #expect(Self.stage(9.5).ink(transition) < 0.5)
        #expect(Self.stage(10 - transition.faded).ink(transition) == 0)
        #expect(Self.stage(10 - transition.faded).staying(transition) > 0.5)
        let last = Self.stage(10 - Motion.Format.wide.rate.period).staying(transition)
        #expect(last > 0.05 && last < 0.5)
        #expect(Self.stage(10 + Story.Transition.gone).staying(transition) == 0)
        #expect(Story.Stage.still.staying(transition) == 1)
    }

    @Test
    func `the words said over a passage stay to its last frame where it is washed over, and fade before a cut where it drains`() {
        let last = 10 - Motion.Format.wide.rate.period
        #expect(Self.stage(last, exit: .washes).words == 1)
        #expect(Self.stage(last, exit: .drains).words < 0.2)
        #expect(Self.stage(last, exit: .holds).words < 0.2)
        #expect(Self.stage(5, exit: .drains).words == 1)
    }

    @Test
    func `a title that fades out stays to the last frame of a passage that is washed over`() {
        let showing = Story.Title.Showing.fadingOut(before: 0.4, over: 0.8)
        #expect(showing.opacity(on: Self.stage(9.9, exit: .washes)) == 1)
        #expect(showing.opacity(on: Self.stage(9.9, exit: .drains)) == 0)
        #expect(showing.opacity(on: Self.stage(9.9, exit: .holds)) == 0)
    }

    @Test
    func `the wash's edge is wet while it runs and dry as it leaves the page, and the words said lie over it`() {
        let format = Motion.Format.wide
        #expect(Story.Transition.Wash.wetness(0.5) == 1)
        #expect(Story.Transition.Wash.wetness(1) == 0)
        let words: [Picture.Element] = [.layer(Picture.Layer(Picture(), opacity: 0.5))]
        let washed = Story.Transition.Wash.picture(of: Picture(), over: Picture(), at: 0.5, on: format, words: words)
        #expect(washed.elements.last == words.last)
        #expect(washed.elements.count == 4)
        // The words of the passage before lie over its last frame and under the wash: whole as it sets off, gone long before the foot.
        let leaving = Story.Transition.Wash.picture(of: Picture(), over: Picture(), at: 0.5, on: format, leaving: words)
        #expect(leaving.elements[1] == words[0] && leaving.elements.count == 4)
        #expect(Story.Transition.Wash.left(0) == 1 && Story.Transition.Wash.left(0.3) == 0)
        #expect(Story.Transition.Wash.settled(0.5) == 0 && Story.Transition.Wash.settled(1) == 1)
    }

    @Test
    func `the last frame kept under a wash is drawn once for a passage, and anew for another`() {
        let last = Story.Transition.Wash.Last()
        let (one, two) = (Picture([.layer(Picture.Layer(Picture(), opacity: 0.5))]), Picture())
        var drawn = 0
        let draw: (Picture) -> (Picture.Kept) -> Picture = { picture in
            { _ in
                drawn += 1
                return picture
            }
        }
        #expect(last.picture(before: 1, draw: draw(one)) == one)
        #expect(last.picture(before: 1, draw: draw(two)) == one)
        #expect(last.picture(before: 3, draw: draw(two)) == two)
        #expect(drawn == 2)
    }
}
