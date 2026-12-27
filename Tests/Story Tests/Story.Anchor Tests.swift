import Ordinal
import Rational
import Story
import Testing

@Suite
struct `Story.Anchor Tests` {
    @Test
    func `an anchor is described by what it names`() {
        let described: [Story.Anchor] = [
            .mark("door"), .film(2), .start(1), .end(1), .after("ezel", in: 0), .after("ezel", in: 0, occurrence: 1),
            Story.Anchor(paragraph: 0, word: "ezel", before: true),
        ]
        #expect(
            described.map(\.description) == [
                "mark {door}", "2 s into the film", "start in paragraph 1", "end in paragraph 1", "\"ezel\" in paragraph 0", "\"ezel\" (2) in paragraph 0",
                "before \"ezel\" in paragraph 0",
            ]
        )
    }
}
