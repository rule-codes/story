import Film
import ISO_14496_22_Test_Support
import Motion_Reel
import Ordinal
import Picture
import Rational
import Story
import Testing

@Suite
struct `Story.Proof Tests` {
    struct Room: Story.Place {
        enum Turn: Hashable, Sendable, CaseIterable {
            case enters
            case leaves
        }

        func making(over: [Picture.Element]) -> Picture.Making {
            Picture.Making { _ in Picture(over) }
        }
    }

    static let shown = Story.Proof(name: "hall", format: .wide, length: 4) { seconds throws(Typesetting.Error) -> Picture in
        [.group(Picture.Group(Picture([]), transform: .translation(x: seconds.map(Story.seconds) ?? -1, y: 0)))]
    }

    @Test
    func `a proof of a place with no turns named takes all of them`() {
        let proof = Story.Proof("room", Room())
        #expect(proof.length == Story.Proof.lead + 2 * Story.Proof.spacing + Story.Proof.tail)
    }

    @Test
    func `a proof's film draws the proof at each frame's age`() throws {
        let cut = Self.shown.film(over: .black, face: `Proof Tests`.face)
        let picture = try cut.reel.picture(at: 60)
        #expect(picture.elements.contains(try #require(Self.shown.picture(2).elements.first)))
    }

    @Test
    func `a sheet draws each proof with its name under it`() throws {
        let cut = Story.Proof.sheet([Self.shown], over: .black, face: `Proof Tests`.face, ink: .black)
        #expect(try cut.reel.picture(at: 0).elements.count >= 2)
    }
}
