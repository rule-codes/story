public import Rational

extension Story.Schedule where Scene == Story.Scene {

    /// What happens in the picture of the beat named `name`, as its place says, at the instants of the film, in
    /// order: only what happens while the beat is on screen. A place counts from the start of its passage, so
    /// what a beat that continues a passage shows is found under that beat's own name.
    public func events(in name: Swift.String) -> [Story.Event] {
        guard let index = index(of: name) else { return [] }
        let layers = beats.layers
        let timed = layers[Int(bitPattern: index)]
        let origin = layers[Int(bitPattern: passage(of: index).lowerBound)].lifetime.lowerBound
        return timed.content.beat.scene.events(moment(index, at: nil).stage)
            .map { event in
                var event = event
                event.at += origin
                return event
            }
            .filter { timed.lifetime.contains($0.at) }
            .sorted { $0.at < $1.at }
    }

    /// The instants of the film at which `what` happens in the picture of the beat named `name`, in order; none
    /// where the beat's place never says so.
    public func happened(_ what: some Hashable & Sendable, in name: Swift.String) -> [Rational] {
        events(in: name).filter { $0.names(what) }.map(\.at)
    }

    /// The instants of the film at which one passage gives way to the next by `way`, in order: the start of each
    /// passage that comes so. A wash runs down the page from there for `Story.Transition.Wash.span`.
    public func turned(by way: Story.Transition.Way) -> [Rational] {
        let layers = beats.layers
        return layers.indices.dropFirst().compactMap { position in
            guard !layers[position].content.beat.continues, self.way(after: position - 1) == way else { return nil }
            return layers[position].lifetime.lowerBound
        }
    }
}
