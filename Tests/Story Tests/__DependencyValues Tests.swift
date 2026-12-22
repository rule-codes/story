import Dependency
import Story
import Testing

@Suite
struct `__DependencyValues Tests` {
    @Test
    func `a face and a gathering set for a drawing are what it reads`() {
        let points = Story.Transition.Gather.Points(leaving: .init(0.25, 0.75), arrival: .held)
        withDependencies {
            $0.font = `Story.Film Tests`.face
            $0.gather = points
        } operation: {
            @Dependency(\.font) var font
            @Dependency(\.gather) var gather
            #expect(font != nil)
            #expect(gather == points)
        }
    }
}
