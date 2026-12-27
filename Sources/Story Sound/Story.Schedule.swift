#if Sound
    import Cardinal
    public import ITU_R_BS_1770
    import ITU_R_BS_1770_Signal
    import Ordinal
    import Rate
    public import Rational
    public import Signal
    public import Sound
    public import Story
    import Threefry

    extension Story.Schedule {
        public static var under: Signal<Float>.Decibel { Signal<Float>.Decibel(-4) }
        public static var ducking: Signal<Float>.Decibel { Signal<Float>.Decibel(9) }
        public static var loudness: ITU.R.BS.`1770`.Loudness { ITU.R.BS.`1770`.Loudness(-16) }
        public static var ceiling: Signal<Float>.Decibel { Signal<Float>.Decibel(-1) }
        public static var speech: ITU.R.BS.`1770`.Loudness { ITU.R.BS.`1770`.Loudness(-19) }
        public static var peak: Signal<Float>.Decibel { Signal<Float>.Decibel(-2) }
        public static var room: Signal<Float>.Decibel { Signal<Float>.Decibel(-58) }
        public static var fade: Rational { Story.Spans.fade }

        public func mix(
            _ tracks: [Theme: Signal<Float>],
            motifs: [Theme: Story.Motif],
            voice take: Signal<Float>,
            loudness: ITU.R.BS.`1770`.Loudness = Self.loudness
        ) throws(Error) -> Signal<Float> {
            let (music, voiced) = try laid(tracks, motifs: motifs, voice: take)
            return try Error.loudness { () throws(ITU.R.BS.`1770`.Error) in
                try Signal<Float>.Mix(depth: Self.ducking).mixed(music, under: voiced, by: Self.under, loudness: loudness, ceiling: Self.ceiling)
            }
        }

        public func ducking(
            _ tracks: [Theme: Signal<Float>],
            motifs: [Theme: Story.Motif],
            voice take: Signal<Float>
        ) throws(Error) -> (open: Signal<Float>, ducked: Signal<Float>) {
            let (music, voiced) = try laid(tracks, motifs: motifs, voice: take)
            return try Error.loudness { () throws(ITU.R.BS.`1770`.Error) in
                try Signal<Float>.Mix(depth: Self.ducking).ducking(music, under: voiced, by: Self.under)
            }
        }

        func laid(
            _ tracks: [Theme: Signal<Float>],
            motifs: [Theme: Story.Motif],
            voice take: Signal<Float>
        ) throws(Error) -> (music: Signal<Float>, voiced: Signal<Float>) {
            let rate = take.rate
            let count = Cardinal(Self.ticks(length, rate: rate))
            if let missing = cues(motifs).first(where: { tracks[$0.source] == nil }) {
                throw .missing(missing.source)
            }
            return try Error.signal { () throws(Signal<Float>.Error) in
                (try Signal.laid(cues(motifs), of: tracks, rate: rate, count: count), try spoken(take))
            }
        }
    }

    extension Story.Schedule {

        static func ticks(_ instant: Rational, rate: Rate) -> UInt { rate.nearest(to: instant).clamped(UInt.self) }

        public func spoken(_ take: Signal<Float>) throws(Signal<Float>.Error) -> Signal<Float> {
            let cues: [Sound.Cue<Int>] = voice().filter { $0.at >= .zero }.map { line in
                Sound.Cue(
                    of: 0,
                    at: line.at,
                    from: line.take.lowerBound,
                    length: line.take.upperBound - line.take.lowerBound,
                    rise: 0.01,
                    fall: 0.05,
                    gain: .unity
                )
            }
            return try Signal<Float>.laid(cues, of: [0: take], rate: take.rate, count: Cardinal(Self.ticks(length, rate: take.rate)))
        }

        public func mix(
            music: Signal<Float>,
            effects: Signal<Float>,
            voice take: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness = Self.speech,
            loudness: ITU.R.BS.`1770`.Loudness = Self.loudness,
            room: Signal<Float>.Decibel? = Self.room,
            fade: Rational = Self.fade
        ) throws(Error) -> Signal<Float> {
            let laid = try Error.signal { () throws(Signal<Float>.Error) in try spoken(take) }
            return try mix(music: music, effects: effects, said: laid, speech: speech, loudness: loudness, room: room, fade: fade)
        }

        public func mix(
            music: Signal<Float>,
            effects: Signal<Float>,
            said laid: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness = Self.speech,
            loudness: ITU.R.BS.`1770`.Loudness = Self.loudness,
            room: Signal<Float>.Decibel? = Self.room,
            fade: Rational = Self.fade
        ) throws(Error) -> Signal<Float> {
            let mix = Signal<Float>.Mix(depth: Self.ducking, room: room.map { Signal<Float>.Room(level: $0) })
            let whole = try Error.loudness { () throws(ITU.R.BS.`1770`.Error) in
                try mix.mixed(music: music, effects: effects, voice: laid, speech: speech, peak: Self.peak, loudness: loudness, ceiling: Self.ceiling)
            }
            var generator = Threefry.Generator(key: Threefry.Key(seed: 58))
            return try Error.signal { () throws(Signal<Float>.Error) in
                try mix.roomed(whole, using: &generator).faded(in: 0, out: Cardinal(Self.ticks(fade, rate: whole.rate)))
            }
        }

        public func ducking(
            music: Signal<Float>,
            said laid: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness = Self.speech
        ) throws(Error) -> (open: Signal<Float>, ducked: Signal<Float>) {
            return try Error.loudness { () throws(ITU.R.BS.`1770`.Error) in
                try Signal<Float>.Mix(depth: Self.ducking).ducking(music: music, voice: laid, speech: speech, peak: Self.peak)
            }
        }

        public func apart(
            music: Signal<Float>,
            effects: Signal<Float>,
            said laid: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness = Self.speech
        ) throws(Error) -> (voice: Signal<Float>, under: Signal<Float>) {
            return try Error.loudness { () throws(ITU.R.BS.`1770`.Error) in
                try Signal<Float>.Mix(depth: Self.ducking).apart(music: music, effects: effects, voice: laid, speech: speech, peak: Self.peak)
            }
        }
    }

    extension Story.Schedule {
        public static var handover: (out: Rational, in: Rational) { Story.Spans.handover }
        public static var crossfade: Rational { Story.Spans.crossfade }

        private func start(of name: Swift.String) -> Rational? {
            beats.layers.first { $0.content.beat.name == name }?.lifetime.lowerBound
        }

        public func cues(_ motifs: [Theme: Story.Motif]) -> [Sound.Cue<Theme>] {
            let half = Self.crossfade * Rational.half
            var cues: [Sound.Cue<Theme>] = []
            var rest = beats.layers[...]
            var before: Theme?
            var opens = true
            while let first = rest.first {
                guard let theme = first.content.beat.theme, let motif = motifs[theme] else {
                    before = first.content.beat.theme
                    opens = false
                    rest = rest.dropFirst()
                    continue
                }
                let run = rest.prefix { $0.content.beat.theme == theme }
                rest = rest.dropFirst(run.count)
                var last = first
                let start: Rational = opens ? .zero : (before == nil ? first.lifetime.lowerBound : first.lifetime.lowerBound + Self.handover.in)
                let offset: Rational =
                    switch motif.entry {
                    case .restarts(let from): from - start
                    case .anchored(let time, let name): time - (self.start(of: name) ?? start)
                    }
                var pieceStart = start
                var level = first.content.beat.mood.gain
                var rise: Rational = opens ? 0.05 : 1.2
                for next in run.dropFirst() {
                    last = next
                    guard next.content.beat.mood.gain != level else { continue }
                    let boundary = next.lifetime.lowerBound
                    cues.append(
                        Sound.Cue(
                            of: theme,
                            at: pieceStart,
                            from: pieceStart + offset,
                            length: boundary + half - pieceStart,
                            rise: rise,
                            fall: Self.crossfade,
                            gain: motif.gain * level
                        )
                    )
                    pieceStart = boundary - half
                    rise = Self.crossfade
                    level = next.content.beat.mood.gain
                }
                let end = rest.isEmpty ? last.lifetime.upperBound : last.lifetime.upperBound + Self.handover.out
                cues.append(
                    Sound.Cue(
                        of: theme,
                        at: pieceStart,
                        from: pieceStart + offset,
                        length: end - pieceStart,
                        rise: rise,
                        fall: rest.isEmpty ? 1.4 : 1.6,
                        gain: motif.gain * level
                    )
                )
                before = theme
                opens = false
            }
            return cues.map { cue in
                var adjusted = cue
                if adjusted.from < .zero {
                    adjusted.at -= adjusted.from
                    adjusted.length += adjusted.from
                    adjusted.from = .zero
                }
                if let duration = motifs[adjusted.source]?.duration {
                    adjusted.length = Swift.min(adjusted.length, duration - adjusted.from)
                }
                adjusted.length = Swift.max(.zero, adjusted.length)
                return adjusted
            }
        }
    }
#endif
