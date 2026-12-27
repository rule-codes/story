import Motion
import Picture
import Rational
import Story
import Testing

@Suite
struct `Story.Transition Tests` {
    @Test
    func `a transition rested or gathering keeps the rest of its way`() {
        let calm = Story.Transition.calm
        #expect(calm.rested(0.5).rest == 0.5 && calm.rest == 0)
        #expect(calm.gathering().gathers && !calm.gathers)
        #expect(calm.rested(0.5).gathering().arrive == calm.arrive)
    }

    @Test
    func `a wash runs from nothing until its span is over`() {
        #expect(Story.Transition.Wash.progress(at: -1) == 0)
        #expect(Story.Transition.Wash.progress(at: Story.Transition.Wash.span) == nil)
        let half = Story.Transition.Wash.progress(at: Story.Transition.Wash.span * .half)
        #expect(half.map { $0 > 0 && $0 < 1 } == true)
    }

    @Test
    func `a gathering pool grows with its progress and stays by the frame's middle`() {
        let far = Picture.Plane.Point<2>([-500, 9_000])
        let pool = Story.Transition.Gather.pool(2, around: far, on: .wide)
        #expect(pool.seeds[0].center == Picture.Plane.Point<2>([192, 864]))
        #expect(pool.seeds[0].size == 1)
        #expect(Story.Transition.Gather.pool(0.25, around: far, on: .wide).seeds[0].size == 0.25)
    }

    @Test
    func `a gathering picture lays the lettering over it only when there is some`() {
        let centre = Picture.Plane.Point<2>([960, 540])
        let line = Picture.Element.group(Picture.Group(Picture([])))
        let bare = Story.Transition.Gather.picture(of: Picture([]), on: Picture([]), at: 0.5, around: centre, on: .wide)
        let lettered = Story.Transition.Gather.picture(of: Picture([]), on: Picture([]), at: 0.5, around: centre, on: .wide, lettering: [line])
        #expect(lettered.elements.count == bare.elements.count + 1)
    }

    @Test
    func `a gathering passage is drawn whole between its coming and its leaving`() throws {
        func gathered(at instant: Rational, _ transition: Story.Transition = .page.gathering()) -> (covered: Double, leaving: Bool)? {
            Story.Stage(clock: .at(instant), length: 10).gathered(transition)
        }
        #expect(gathered(at: 5) == nil)
        #expect(gathered(at: 0, .page) == nil)
        let coming = try #require(gathered(at: 0))
        #expect(abs(coming.covered - Story.Transition.Gather.least) < 1e-12 && !coming.leaving)
        let leaving = try #require(gathered(at: 10))
        #expect(abs(leaving.covered - Story.Transition.Gather.least) < 1e-12 && leaving.leaving)
    }

    @Test
    func `a turn is the same turn however often it is named`() {
        #expect(Swift.Set([Story.Turn(1), Story.Turn(1), Story.Turn("1")]).count == 2)
    }
}
