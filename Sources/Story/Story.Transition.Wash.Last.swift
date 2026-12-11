public import Ordinal
public import Picture

extension Story.Transition.Wash {

    public final class Last {
        var held: (passage: Ordinal, picture: Picture)?
        var kept = Picture.Kept()

        public init() {}
    }
}

extension Story.Transition.Wash.Last {
    public func picture<Failure: Swift.Error>(before passage: Ordinal, draw: (Picture.Kept) throws(Failure) -> Picture) throws(Failure) -> Picture {
        if let held, held.passage == passage { return held.picture }
        kept = Picture.Kept()
        let picture = try draw(kept)
        held = (passage, picture)
        return picture
    }
}
