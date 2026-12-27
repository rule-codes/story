import Rational
import Story
import Testing

@Suite
struct `Walk Tests` {
    @Test
    func `a walk that has not begun or is over stands still, at any pace`() {
        for instant in [0, 10] as [Rational] {
            #expect(Story.Stage(clock: .at(instant), length: 10).walk(from: 1, over: 4, between: 200, and: 1000, pace: 0).stride == 0)
        }
    }

    static func walk(at seconds: Double) -> Story.Walk {
        Story.Stage(clock: .at(Rational(floatLiteral: seconds)), length: 10).walk(from: 1, over: 4, between: 200, and: 1000, pace: 0.5)
    }

    @Test
    func `a walk knows how far it has come and has still to go`() {
        for seconds in [0.0, 1.0, 1.7, 3.0, 4.2, 5.0, 8.0] {
            let walk = Self.walk(at: seconds)
            #expect(abs(walk.travelled + walk.remaining - 800) < 1e-9)
            #expect(abs(walk.position - 200 - walk.travelled) < 1e-9)
        }
        #expect(Self.walk(at: 0.5).travelled == 0)
        #expect(Self.walk(at: 6).remaining == 0)
    }

    @Test
    func `a stride narrows to rest over the last steps and widens from it over the first`() {
        let ending = stride(from: 4.9, to: 5.0)
        let starting = stride(from: 1.0, to: 1.1)
        let midway = stride(from: 2.8, to: 3.2)
        #expect(ending < 0.05)
        #expect(starting < 0.05)
        #expect(midway > 0.9)
        #expect(Self.walk(at: 5).stride == 0)
        #expect(Self.walk(at: 1).stride == 0)
    }

    func stride(from start: Double, to end: Double) -> Double {
        Swift.stride(from: start, through: end, by: 0.01).map { abs(Self.walk(at: $0).stride) }.max() ?? 0
    }
}
