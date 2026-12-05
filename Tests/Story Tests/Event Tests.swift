import Ordinal
import Picture
import IETF_RFC_5646
import Rational
import Story
import Testing

@Suite
struct `Event Tests` {
    enum Theme: Hashable, Sendable {
        case box
    }

    /// A place where a knock is heard half a second into every line, and a bell long after everything.
    struct Hall: Story.Place {
        enum Turn: Hashable, Sendable {}

        enum Event: Hashable, Sendable {
            case knock(Int)
            case bell
        }

        func making(over: [Picture.Element]) -> Picture.Making {
            Picture.Making { _ in Picture(over) }
        }

        func events(on stage: Story.Stage) -> [Story.Event] {
            stage.lines.indices.map { Story.Event(Event.knock($0), at: stage.lines[$0].lowerBound + 0.5, lasting: 0.25, across: -0.5) }
                + [Story.Event(Event.bell, at: 1000)]
        }
    }

    /// A place that says nothing of what happens in it.
    struct Field: Story.Place {
        enum Turn: Hashable, Sendable {}

        func making(over: [Picture.Element]) -> Picture.Making {
            Picture.Making { _ in Picture(over) }
        }
    }

    static func s(_ seconds: Double) -> Rational { Story.instant(seconds) }

    static let words = Story.Words(.nl, ["one": "A b c. | D e f g.", "two": "I j k l m.", "three": "P q."])

    static let voice = Story.Voice<Swift.String>([
        "one": [s(0.5)..<s(1.6), s(2.4)..<s(3.0)],
        "two": [s(6.0)..<s(8.1)],
        "three": [s(11.0)..<s(11.8)],
    ])

    static let schedule = Story.Schedule(
        Story.Screenplay<Story.Scene, Theme>(tempo: Tempo.minute(72)) {
            Story.Act("all") {
                Story.Beat("one", in: Hall()).theme(.box)
                Story.Beat("two", in: Hall()).continued().leaving(by: .washes).theme(.box)
                Story.Beat("three", in: Field()).theme(.box)
            }
        },
        words: words,
        voice: voice
    )

    @Test
    func `what happens in a place is found at the instant of the film its picture shows it`() throws {
        let schedule = Self.schedule
        let lines = schedule.beats.layers[0].content.lines.layers.map(\.lifetime)
        #expect(schedule.happened(Hall.Event.knock(0), in: "one") == [lines[0].lowerBound + 0.5])
        #expect(schedule.happened(Hall.Event.knock(1), in: "one") == [lines[1].lowerBound + 0.5])
        let event = try #require(schedule.events(in: "one").first)
        #expect(event.names(Hall.Event.knock(0)) && !event.names(Hall.Event.bell))
        #expect(event.lasting == 0.25 && event.across == -0.5)
    }

    @Test
    func `a beat that continues a passage shows what happens while it is on screen, counted from the passage's start`() {
        let schedule = Self.schedule
        let third = schedule.beats.layers[1].content.lines.layers[0].lifetime
        #expect(schedule.events(in: "one").count == 2)
        #expect(schedule.happened(Hall.Event.knock(2), in: "one").isEmpty)
        #expect(schedule.happened(Hall.Event.knock(2), in: "two") == [third.lowerBound + 0.5])
    }

    @Test
    func `what would happen after its beat has left the screen is not found, nor anything in a place that says nothing`() {
        let schedule = Self.schedule
        #expect(schedule.happened(Hall.Event.bell, in: "one").isEmpty)
        #expect(schedule.happened(Hall.Event.bell, in: "two").isEmpty)
        #expect(schedule.events(in: "three").isEmpty)
        #expect(schedule.events(in: "nowhere").isEmpty)
    }

    @Test
    func `a passage that is washed in turns at its start, and one that continues does not turn`() {
        let schedule = Self.schedule
        #expect(schedule.turned(by: .washes) == [schedule.beats.layers[2].lifetime.lowerBound])
        #expect(schedule.turned(by: .drains).isEmpty)
        #expect(schedule.turned(by: .holds).isEmpty)
    }
}
