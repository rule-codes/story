public import Rational

extension Story.Schedule {
    /// The instants of the film over which line `line` of the words under `key` is heard, counted through every
    /// beat that says those words; nil where no beat says that line. What follows a spoken line, a note or an
    /// effect, is set on this, so it stays with its line when the film's timing moves.
    public func said(_ key: Swift.String, line: Int) -> Range<Rational>? {
        for timed in beats.layers where timed.content.beat.words == key {
            let lines = timed.content.lines.layers
            let index = line - (timed.content.beat.lines?.lowerBound ?? 0)
            if lines.indices.contains(index) { return lines[index].lifetime }
        }
        return nil
    }
}
