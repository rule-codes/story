import Rational
import Story
import Testing

@Suite
struct `Story Tests` {
    @Test
    func `a number of seconds is an instant to the millisecond`() throws {
        #expect(try Story.instant(1.6) == 1.6)
        #expect(try Story.instant(0.0014) == 0.001)
    }

    @Test(arguments: [Double.nan, .infinity, -.infinity])
    func `a number that is no time is no instant`(seconds: Double) {
        #expect(throws: Rational.Error.self) { try Story.instant(seconds) }
    }
}
