import Dependency
public import Picture

extension Story {

    public protocol Place: Sendable {
        associatedtype Turn: Hashable & Sendable

        var way: Story.Transition.Way { get }

        var leaving: Story.Transition.Gather.Share? { get }

        func making(over: [Picture.Element]) -> Picture.Making

        func events(on stage: Story.Stage) -> [Story.Event]
    }
}

extension Story.Place {

    public func events(on stage: Story.Stage) -> [Story.Event] { [] }
}

extension Story.Place {

    public var way: Story.Transition.Way { .drains }

    public var leaving: Story.Transition.Gather.Share? { nil }
}

extension Story.Place {

    public func making(_ moment: Story.Moment, on format: Motion.Format, over: [Picture.Element] = []) -> Picture.Making {
        let place = self
        return Picture.Making { kept throws(Typesetting.Error) in
            try Story.drawn(
                with: {
                    $0.moment = moment
                    $0.stage = moment.stage
                    $0.format = format
                },
                drawing: { () throws(Typesetting.Error) in try place.making(over: over).picture(kept) }
            )
        }
    }

    public func picture(_ moment: Story.Moment, on format: Motion.Format, over: [Picture.Element] = []) throws(Typesetting.Error) -> Picture {
        try making(moment, on: format, over: over).picture(Picture.Kept())
    }
}
