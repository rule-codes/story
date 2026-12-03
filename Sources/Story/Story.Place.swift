import Dependencies
public import Picture

extension Story {

    /// Where a beat is set: a value that names the turns that can happen there and draws its picture. A place is
    /// a pure function of the frame's inputs, which it reads from the dependencies in scope (`\.moment`, `\.stage`,
    /// `\.format`, `\.transition`); it is written once and set in any story.
    public protocol Place: Sendable {
        associatedtype Turn: Hashable & Sendable

        /// The way a beat set here gives way to the next, where the beat names none.
        var way: Story.Transition.Way { get }

        /// How the picture of the frame in scope is made, with `over` laid on top: made in that frame's scope, with
        /// what the pictures made before it left.
        func making(over: [Picture.Element]) -> Picture.Making

        /// What happens in the place's picture over a passage on `stage`, each with its instant from the start
        /// of the passage. A place says this from the stage it is handed, never from the frame in scope: a
        /// schedule asks it once for the whole passage, with nothing drawn.
        func events(on stage: Story.Stage) -> [Story.Event]
    }
}

extension Story.Place {

    /// Nothing happens in a place that says nothing else.
    public func events(on stage: Story.Stage) -> [Story.Event] { [] }
}

extension Story.Place {

    /// A place's washes sink back into the paper, where it says nothing else.
    public var way: Story.Transition.Way { .drains }
}

extension Story.Place {

    /// How the picture of a frame is made: `moment` on `format`, bound as the frame's inputs around making it.
    public func making(_ moment: Story.Moment, on format: Motion.Format, over: [Picture.Element] = []) -> Picture.Making {
        Picture.Making { [self] kept throws(Typesetting.Error) in
            let made = withDependencies {
                $0.moment = moment
                $0.stage = moment.stage
                $0.format = format
            } operation: {
                Result { () throws(Typesetting.Error) -> Picture in try self.making(over: over).picture(kept) }
            }
            return try made.get()
        }
    }

    /// The picture of one frame alone, `moment` on `format`, made with nothing kept from any frame before it.
    public func picture(_ moment: Story.Moment, on format: Motion.Format, over: [Picture.Element] = []) throws(Typesetting.Error) -> Picture {
        try making(moment, on: format, over: over).picture(Picture.Kept())
    }
}
