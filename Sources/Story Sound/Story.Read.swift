#if Sound
    import Cardinal
    public import Story
    public import Rational
    public import Signal
    import Sound

    extension Story.Read {

        /// The recording `take` laid on a film of `length` as the read is: each paragraph's piece set at its instant
        /// with 10 ms edges, on two channels.
        public func spoken(_ take: Signal<Float>, length: Rational) throws(Signal<Float>.Error) -> Signal<Float> {
            let cues: [Sound.Cue<Int>] = laid.map { paragraph in
                let from = Swift.max(.zero, paragraph.from)
                return Sound.Cue(
                    of: 0,
                    at: paragraph.at,
                    from: from,
                    length: (paragraph.until ?? take.duration) - from,
                    rise: 0.01,
                    fall: 0.01,
                    gain: .unity
                )
            }
            let count = Cardinal(UInt(Swift.max(0, take.rate.nearest(to: length).exactly(Int.self) ?? 0)))
            return try Signal<Float>.laid(cues, of: [0: take], rate: take.rate, count: count)
        }
    }
#endif
