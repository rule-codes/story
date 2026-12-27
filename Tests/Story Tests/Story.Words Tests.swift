import IETF_RFC_5646
import Story
import Testing

@Suite
struct `Story.Words Tests` {
    static let words = Story.Words(.nl, ["one": "A{first} b. | / C d.", "two": "{open} {also}"])

    @Test
    func `the lines of a key are its words, without pauses and marks, and a key unknown has none`() {
        #expect(Self.words.lines("one") == [["A", "b."], ["C", "d."]])
        #expect(Self.words.lines("none").isEmpty)
    }

    @Test
    func `a script takes each key once, in the order given`() {
        let script = Self.words.script(["two", "one", "two"])
        #expect(script.map(\.key) == ["two", "one"])
        #expect(script[1].lines == Self.words.lines("one"))
    }

    @Test
    func `a mark with no word after it stands at its paragraph's end`() throws {
        let marks = try Self.words.marks()
        #expect(marks["open"] == .end(1))
        #expect(marks["also"] == .end(1))
        #expect(marks["first"] == .after("A", in: 0))
    }

    @Test
    func `a paragraph without marks counts as one`() throws {
        #expect(try Story.Words(.nl, ["one": "A b.", "two": "{door}C."]).marks() == ["door": Story.Anchor(paragraph: 1, word: "C.", before: true)])
    }

    @Test
    func `an anchor on a word said twice says which of the two it means`() {
        #expect(Story.Anchor.after("a", in: 0, occurrence: 1).description == "\"a\" (2) in paragraph 0")
    }
}
