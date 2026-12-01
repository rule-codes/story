import Film
import ISO_14496_22_Test_Support
import Motion_Reel
import Ordinal
import Rational
import Story
import Testing

@Suite
struct `Proof Tests` {
    /// A face made in memory: every character the missing glyph, a box, and the space without ink.
    static let face = ISO.`14496`.`22`.FontFile(
        sketches: [
            ISO.`14496`.`22`.Sketch(advance: 500, contours: [[(40, 0), (460, 0), (460, 700), (40, 700)]]),
            ISO.`14496`.`22`.Sketch(advance: 250),
        ],
        mapping: [0x20: 1]
    )

    static func proof(_ name: Swift.String, on format: Motion.Format) -> Story.Proof {
        Story.Proof(name: name, format: format, length: 4) { _ throws(Typesetting.Error) -> Picture in [] }
    }

    @Test
    func `a proof sheet is one frame a proof, in order, printed on one sheet`() throws {
        let proofs = [Self.proof("hall", on: .wide), Self.proof("stair", on: .portrait), Self.proof("yard", on: .wide)]
        let cut = Story.Proof.sheet(proofs, over: Picture.Color(hex: 0xF0E0C0), face: Self.face, ink: Picture.Color(hex: 0x203040))
        let parts = cut.parts.layers
        #expect(parts.map(\.content.key) == ["hall", "stair", "yard"])
        #expect(parts[0].lifetime.lowerBound == 0)
        #expect(parts[1].lifetime.lowerBound == parts[0].lifetime.upperBound)
        #expect(parts[2].lifetime.lowerBound == parts[1].lifetime.upperBound)
        #expect(parts[1].lifetime.upperBound - parts[1].lifetime.lowerBound == parts[0].lifetime.upperBound)
        let sheet = cut.proofs.reel["gallery"]?.sheets.first
        #expect(sheet?.frames == [0, 1, 2].map { Ordinal(UInt($0)) })
        #expect(sheet?.columns == 8)
        for part in parts { _ = try part.content.building() }
    }

    @Test
    func `a proof's own film is one part as long as its passage`() throws {
        let cut = Self.proof("stair", on: .portrait).film(over: Picture.Color(hex: 0xF0E0C0), face: Self.face)
        let parts = cut.parts.layers
        #expect(parts.map(\.content.key) == ["stair"])
        #expect(parts[0].lifetime == 0..<4)
        #expect(cut.format == .portrait)
        _ = try parts[0].content.building()
    }
}
