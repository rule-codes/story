import Story
import Testing

@Suite
struct `Story.Acts.Builder Tests` {
    static func act(_ name: Swift.String) -> Story.Act<Story.Scene, Int> {
        Story.Act(name, beats: [])
    }

    static func names(@Story.Acts<Int>.Builder _ acts: () -> Story.Acts<Int>) -> [Swift.String] {
        acts().acts.map(\.name)
    }

    static func told(wide: Bool) -> [Swift.String] {
        names {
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
            Story.Acts([act("c"), act("d")])
        }
    }

    @Test
    func `an act of scenes is a script of itself alone`() {
        let script: some Story.Script<Int> = Self.act("alone")
        #expect(script.acts.map(\.name) == ["alone"])
    }

    @Test
    func `acts and whole scripts written under if, else and for are kept in the order written`() {
        #expect(Self.told(wide: true) == ["opening", "first", "a", "b", "c", "d"])
        #expect(Self.told(wide: false) == ["second", "a", "b", "c", "d"])
    }

    @Test
    func `a loop that never runs gives nothing`() {
        #expect(Story.Acts<Int>.Builder.buildArray([]).acts.isEmpty)
    }
}
