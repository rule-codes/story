import Rational
import Story
import Testing
import Transcript

@Suite
struct `Story.Voice Tests` {
    static func heard(_ words: [(text: Swift.String, over: Range<Rational>)], as lines: [[Swift.String]]) -> [Range<Rational>?]? {
        Story.Voice<Int>([(key: 1, lines: lines)], heard: Transcript(words.map { Transcript.Word($0.text, over: $0.over) })).lines[1]
    }

    @Test
    func `a line lasts over the words heard after it that no line has, and never into the next`() {
        let lines = [["Er", "was"], ["eens"], ["ezel"]]
        let stray: [(text: Swift.String, over: Range<Rational>)] = [
            ("hm", 0..<1), ("Er", 2..<3), ("was", 3..<4), ("eh", 4..<5), ("eens", 6..<7), ("mm", 7..<9), ("ezel", 8..<9), ("hoor", 9..<12),
        ]
        #expect(Self.heard(stray, as: lines) == [2..<5, 6..<8, 8..<12])
        #expect(Self.heard(Swift.Array(stray.prefix(4)), as: lines) == [2..<5, nil, nil])
        #expect(Self.heard([], as: lines) == [nil, nil, nil])
    }

    @Test
    func `each entry of the script has the words of its own paragraph`() {
        let heard = Transcript([Transcript.Word("Er", over: 0..<1), Transcript.Word("was", over: 2..<3)])
        let voice = Story.Voice<Int>([(key: 1, lines: [["Er"]]), (key: 2, lines: [["was"]])], heard: heard)
        #expect(voice.lines == [1: [0..<1], 2: [2..<3]])
    }

    @Test
    func `an estimated voice gives each word its pace, with a pause after each line and each entry`() throws {
        typealias Voice = Story.Voice<Swift.String>
        let voice = Voice(estimating: [(key: "one", lines: [["a", "b"], ["c"]]), (key: "two", lines: [[]])])
        let one = try #require(voice.lines["one"])
        let first = try #require(one[0])
        let second = try #require(one[1])
        let other = try #require(voice.lines["two"])
        let two = try #require(other[0])
        #expect(first == 0..<(2 * Voice.pace))
        #expect(second.lowerBound == first.upperBound + Voice.pause)
        #expect(second.upperBound - second.lowerBound == Voice.pace)
        #expect(two.lowerBound == second.upperBound + 2 * Voice.pause)
        #expect(two.upperBound - two.lowerBound == Voice.pace)
    }
}
