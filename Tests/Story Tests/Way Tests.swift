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
    func `in a passage that drains, what stays is whole while the rest goes, and goes last`() {
        let transition = Story.Transition.calm
        #expect(Self.stage(9.5).staying(transition) == 1)
        #expect(Self.stage(9.5).ink(transition) < 0.5)
        #expect(Self.stage(10 - transition.faded).ink(transition) == 0)
        #expect(Self.stage(10 - transition.faded).staying(transition) > 0)
        #expect(Self.stage(9.97).staying(transition) == 0)
        #expect(Story.Stage.still.staying(transition) == 1)
    }

    @Test
    func `a transition that rests does not begin to leave until what was said has stood`() {
        let rested = Story.Transition.calm.rested(0.45)
        // The last line ends 1.2 s before the passage does: the rest is kept, and the leaving is shorter.
        let late = Self.stage(9, lines: [8..<8.8])
        #expect(late.sink(rested) == 9.25)
        #expect(late.ink(rested) == 1)
        #expect(late.draining(rested) == 10 - rested.faded - 9.25)
        // It ends 0.8 s before: the passage still takes its least time to leave.
        let short = Self.stage(9, lines: [8..<9.2])
        #expect(short.sink(rested) == 10 - rested.faded - Story.Transition.least)
        // It ends long before: the passage leaves as it would without a rest.
        let early = Self.stage(9, lines: [1..<2])
        #expect(early.sink(rested) == 10 - rested.fade)
        #expect(early.sink(.calm) == late.sink(.calm))
    }

    @Test
    func `a wash down the page covers none of it at first and all of it at the end, and never runs back`() throws {
        let format = Motion.Format.wide
        let height = format.size.height.underlying
        let width = format.size.width.underlying
        func onPage(_ progress: Double) -> [Double] {
            Story.Transition.Wash.front(progress, on: format).outline(0).filter { $0[0] >= 0 && $0[0] <= width && $0[1] > -height }.map { $0[1] }
        }
        #expect(try #require(onPage(0).max()) < 0)
        #expect(try #require(onPage(1).min()) > height)
        let edges = stride(from: 0.0, through: 1.0, by: 0.05).map { Story.Transition.Wash.edge($0, on: format) }
        #expect(zip(edges, edges.dropFirst()).allSatisfy { $0 < $1 })
        #expect(Story.Transition.Wash.progress(at: 0) == 0)
        let run = stride(from: 0, to: 33, by: 1).compactMap { Story.Transition.Wash.progress(at: Rational($0) * format.rate.period) }
        #expect(zip(run, run.dropFirst()).allSatisfy { $0 < $1 })
        #expect(Story.Transition.Wash.progress(at: Story.Transition.Wash.span) == nil)
    }

    @Test
    func `the last frame kept under a wash is drawn once for a passage, and anew for another`() {
        let last = Story.Transition.Wash.Last()
        let (one, two) = (Picture([.layer(Picture.Layer(Picture(), opacity: 0.5))]), Picture())
        var drawn = 0
        let draw: (Picture) -> (Picture.Kept) -> Picture = { picture in { _ in drawn += 1; return picture } }
        #expect(last.picture(before: 1, draw: draw(one)) == one)
        #expect(last.picture(before: 1, draw: draw(two)) == one)
        #expect(last.picture(before: 3, draw: draw(two)) == two)
        #expect(drawn == 2)
    }
}
