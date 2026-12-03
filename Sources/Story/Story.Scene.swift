public import Picture

extension Story {

    /// What is on screen during a beat: the picture its place draws of a moment, the framing it opens on, and what
    /// each line brings.
    public struct Scene: Sendable {
        public var picture: @Sendable (Story.Moment, Motion.Format, [Picture.Element], Picture.Kept) throws(Typesetting.Error) -> Picture
        /// What happens in the picture over a passage on a stage, as its place says.
        public var events: @Sendable (Story.Stage) -> [Story.Event]
        public var opening: Story.Framing?
        public var lines: [Line]
        /// The way its place gives way to the next, where the beat names none.
        public var way: Story.Transition.Way

        public init<P: Story.Place>(_ place: P, opening: Story.Framing? = nil, lines: [Story.Line<P.Turn>] = []) {
            self.picture = { moment, format, over, kept throws(Typesetting.Error) in
                try place.making(moment, on: format, over: over).picture(kept)
            }
            self.events = { stage in place.events(on: stage) }
            self.opening = opening
            self.way = place.way
            self.lines = lines.map { Line(turn: $0.turn.map { Story.Turn($0) }, framing: $0.framing, at: $0.at, span: $0.span) }
        }
    }
}
