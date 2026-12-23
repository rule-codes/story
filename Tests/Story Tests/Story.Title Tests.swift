import Dependency
import Picture
import Story
import Testing

@Suite
struct `Story.Title Tests` {
    static let title = Story.Title([.init("Yard", size: 120, baseline: 540)], .fadingIn(from: 0, over: 1))

    @Test
    func `a title is set in one layer once it shows, and not without a face`() {
        withDependencies {
            $0.stage = Story.Stage(clock: .at(5), length: 10)
            $0.font = `Story.Film Tests`.face
        } operation: {
            #expect(Self.title.elements(.black).count == 1)
        }
        withDependencies {
            $0.stage = Story.Stage(clock: .at(5), length: 10)
        } operation: {
            #expect(Self.title.elements(.black).isEmpty)
        }
    }
}
