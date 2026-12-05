public import Ordinal
public import Picture

extension Story.Transition.Wash {

    /// The last frame of the passage a wash runs over, kept by whoever draws the passage it brings: drawn once
    /// for that passage, with what its own making kept.
    public final class Last {
        var held: (passage: Ordinal, picture: Picture)?
        var kept = Picture.Kept()

        public init() {}
    }
}

extension Story.Transition.Wash.Last {
    /// The last frame of the passage before `passage`, drawn by `draw` where another passage's is held.
    public func picture<Failure: Swift.Error>(before passage: Ordinal, draw: (Picture.Kept) throws(Failure) -> Picture) throws(Failure) -> Picture {
        if let held, held.passage == passage { return held.picture }
        kept = Picture.Kept()
        let picture = try draw(kept)
        held = (passage, picture)
        return picture
    }
}
