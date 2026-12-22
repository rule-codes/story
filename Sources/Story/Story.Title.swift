import Dependency
public import Picture

extension Story {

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

    public func elements(_ tint: Picture.Color) -> [Picture.Element] {
        @Dependency(\.stage) var stage
        @Dependency(\.format) var format
        @Dependency(\.font) var font
        @Dependency(\.transition) var transition
        let opacity = self.opacity(on: stage, transition)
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

    public func opacity(on stage: Story.Stage, _ transition: Story.Transition) -> Double {
        showing.opacity(on: stage) * stage.ink(transition)
    }
}

extension Story.Title: Swift.Equatable {}
extension Story.Title: Swift.Hashable {}
