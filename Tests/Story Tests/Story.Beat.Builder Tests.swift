import Story
import Testing

@Suite
struct `Story.Beat.Builder Tests` {
    static func beat(_ words: Swift.String) -> Story.Beat<Int, Int> {
        Story.Beat(words, scene: 0, theme: nil)
    }

    static func words(wide: Bool) -> [Swift.String] {
        Story.Act<Int, Int>("act") {
            if wide {
                beat("opening")
            }
            if wide {
                beat("first")
            } else {
                beat("second")
            }
            for words in ["a", "b"] {
                beat(words)
            }
        }
        .beats.map(\.words)
    }

    @Test
    func `beats written under if, else and for are kept in the order written`() {
        #expect(Self.words(wide: true) == ["opening", "first", "a", "b"])
        #expect(Self.words(wide: false) == ["second", "a", "b"])
    }

    @Test
    func `a modifier changes what it names and leaves the rest`() {
        let plain = Self.beat("one")
        #expect(plain.mood(.quiet).mood == .quiet && plain.mood == .warm)
        #expect(plain.resting().rests && !plain.rests)
        #expect(plain.subtitled && !plain.unsubtitled().subtitled)
        #expect(plain.saying(1..<3).lines == 1..<3 && plain.lines == nil)
        #expect(plain.mood(.quiet).words == plain.words)
    }

    @Test
    func `a loop that never runs gives nothing`() {
        #expect(Story.Beat<Int, Int>.Builder.buildArray([]).isEmpty)
    }
}
