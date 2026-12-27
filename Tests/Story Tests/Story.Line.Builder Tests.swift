import Story
import Testing

@Suite
struct `Story.Line.Builder Tests` {
    static func turns(wide: Bool) -> [Story.Turn?] {
        Story.Beat<Story.Scene, Int>("one", in: `Place Tests`.Road()) {
            if wide {
                Story.Line(.walks)
            }
            if wide {
                Story.Line(.walks, .near)
            } else {
                Story.Line()
            }
            for _ in 0..<2 {
                Story.Line(.walks)
            }
        }
        .scene.lines.map(\.turn)
    }

    @Test
    func `lines written under if, else and for are kept in the order written`() {
        let walks = Story.Turn(`Place Tests`.Road.Turn.walks)
        #expect(Self.turns(wide: true) == [walks, walks, walks, walks])
        #expect(Self.turns(wide: false) == [nil, walks, walks])
    }

    @Test
    func `a loop that never runs gives nothing`() {
        #expect(Story.Line<Int>.Builder.buildArray([]).isEmpty)
    }
}
