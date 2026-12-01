import Dependencies
public import Picture

extension Story {

    /// Words laid over a place in the film's typeface, multiplied into the paper: a title, a byline, an end. Each
    /// line is centred on the format, its size and baseline in points of a 1920-wide frame, and set smaller where it
    /// would be wider than most of the frame.
    public struct Title: Sendable {
        public var lines: [Line]
        public var showing: Showing

        public init(_ lines: [Line], _ showing: Showing) {
            self.lines = lines
            self.showing = showing
        }
    }
}

extension Story.Title {

    /// The words as laid over the frame in scope, painted in `tint`, or nothing where they are not shown or no
    /// typeface is bound.
    public func elements(_ tint: Picture.Color) -> [Picture.Element] {
        @Dependency(\.stage) var stage
        @Dependency(\.format) var format
        @Dependency(\.font) var font
        let opacity = showing.opacity(on: stage)
        guard opacity > 0.001, let font else { return [] }
        let width = format.size.width.underlying
        let scale = width / 1920
        let set: [Picture.Element] = lines.compactMap { line in
            do throws(Typesetting.Error) {
                return try Typesetting.Text(line.text, font: font, size: line.size * scale, fitting: width * 0.86, least: 20)
                    .placed(Picture.Shape.Fill(.solid(tint)), at: Picture.Plane.Point<2>([width / 2, line.baseline * scale]), anchor: .center)
            } catch {
                return nil
            }
        }
        return set.isEmpty ? [] : [.layer(Picture.Layer(Picture(set), opacity: Float(opacity), blend: .multiply))]
    }
}
