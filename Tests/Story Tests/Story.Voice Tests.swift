import Rational
import Story
import Testing

@Suite
struct `Story.Voice Tests` {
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
