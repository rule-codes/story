import Story
import Tempo
import Testing

@Suite
struct `Story.Act.Builder Tests` {
    static func act(_ name: Swift.String) -> Story.Act<Int, Int> {
        Story.Act(name, beats: [])
    }

    static func names(wide: Bool) -> [Swift.String] {
        Story.Screenplay<Int, Int>(tempo: Tempo.minute(60)) {
            if wide {
                act("opening")
            }
            if wide {
                act("first")
            } else {
                act("second")
            }
            for name in ["a", "b"] {
                act(name)
            }
        }
        .acts.map(\.name)
    }

    @Test
    func `acts written under if, else and for are kept in the order written`() {
        #expect(Self.names(wide: true) == ["opening", "first", "a", "b"])
        #expect(Self.names(wide: false) == ["second", "a", "b"])
    }

    @Test
    func `a loop that never runs gives nothing`() {
        #expect(Story.Act<Int, Int>.Builder.buildArray([]).isEmpty)
    }
}
