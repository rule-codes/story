import Dependency
import Picture
import Story
import Story_Test_Support
import Testing

#if Watercolor
    import Story_Watercolor
#endif

@Suite
struct `Story.Laws Tests` {
    @Test
    func `a film says every beat in each language, and names each act once`() {
        #expect(Story.Laws.says(`Story.Film Tests`.Tale()))
        #expect(Story.Laws.says(`Story.Film Tests`.Read()))
        #expect(Story.Laws.names(`Story.Film Tests`.Tale().body))
    }

    @Test
    func `a place draws a moment the same each time`() throws {
        #expect(try Story.Laws.redraws(`Place Tests`.Road(), at: .still, on: .wide))
    }

    #if Watercolor
        @Test
        func `a painted place draws a moment the same each time`() throws {
            let holds = try withDependencies {
                $0.transition = .page
                $0.font = `Story.Film Tests`.face
            } operation: {
                try Story.Laws.repaints(`Story.Painting Tests`.Framed(), at: Story.Moment(stage: `Story.Painting Tests`.stage), on: .wide)
            }
            #expect(holds)
        }
    #endif
}
