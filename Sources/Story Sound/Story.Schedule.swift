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
        /// How quiet the room's tone under a played film is, against full scale.
        public static var room: Signal<Float>.Decibel { Signal<Float>.Decibel(-58) }
        /// How long a played film's whole sound takes to fall to silence at its end, in seconds.
        public static var fade: Rational { 1.5 }

        /// Mixes themed music `tracks` under narration `take` according to `motifs`, the whole brought to
        /// `loudness` below a true peak of -1 dB.
        public func mix(
            _ tracks: [Theme: Signal<Float>],
            motifs: [Theme: Story.Motif],
            voice take: Signal<Float>,
            loudness: ITU.R.BS.`1770`.Loudness = Self.loudness
        ) throws(Error) -> Signal<Float> {
            let (music, voiced) = try laid(tracks, motifs: motifs, voice: take)
            return try Self.lifted { () throws(ITU.R.BS.`1770`.Error) in
                try Signal<Float>.Mix(depth: Self.ducking).mixed(music, under: voiced, by: Self.under, loudness: loudness, ceiling: Self.ceiling)
            }
        }

        /// The music `mix(_:motifs:voice:loudness:)` lays, before and after it gives way under the narration.
        public func ducking(
            _ tracks: [Theme: Signal<Float>],
            motifs: [Theme: Story.Motif],
            voice take: Signal<Float>
        ) throws(Error) -> (open: Signal<Float>, ducked: Signal<Float>) {
            let (music, voiced) = try laid(tracks, motifs: motifs, voice: take)
            do throws(ITU.R.BS.`1770`.Error) {
                return try Signal<Float>.Mix(depth: Self.ducking).ducking(music, under: voiced, by: Self.under)
            } catch {
                throw .loudness(error)
            }
        }

        /// Themed music `tracks` laid by `motifs` for the film's length, and the narration `take` laid by its lines.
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
            do throws(Signal<Float>.Error) {
                return (try Signal.laid(cues(motifs), of: tracks, rate: rate, count: count), try spoken(take))
            } catch {
                throw .signal(error)
            }
        }

        static func lifted(_ make: () throws(ITU.R.BS.`1770`.Error) -> Signal<Float>) throws(Error) -> Signal<Float> {
            do throws(ITU.R.BS.`1770`.Error) {
                return try make()
            } catch {
                throw .loudness(error)
            }
        }
    }

    extension Story.Schedule {

        /// The samples of `rate` before `instant`, the nearest tick, none before the start.
        static func ticks(_ instant: Rational, rate: Rate) -> UInt {
            UInt(Swift.max(0, rate.nearest(to: instant).exactly(Int.self) ?? 0))
        }

        /// The narration `take` laid on the film: each line cropped from the take and set where the schedule
        /// hears it, on two channels as long as the film.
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

        /// The film's sound from a score that is played, not cut from tracks: `music` ducked under the narration
        /// `take` laid by its lines, `effects` beside it, the voice brought to `speech` and the whole to
        /// `loudness`, over a room's tone at `room` and falling to silence over its last `fade` seconds, as long as
        /// the film.
        public func mix(
            music: Signal<Float>,
            effects: Signal<Float>,
            voice take: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness = Self.speech,
            loudness: ITU.R.BS.`1770`.Loudness = Self.loudness,
            room: Signal<Float>.Decibel? = Self.room,
            fade: Rational = Self.fade
        ) throws(Error) -> Signal<Float> {
            let laid: Signal<Float>
            do throws(Signal<Float>.Error) {
                laid = try spoken(take)
            } catch {
                throw .signal(error)
            }
            return try mix(music: music, effects: effects, said: laid, speech: speech, loudness: loudness, room: room, fade: fade)
        }

        /// The film's sound from a played score and a voice already laid on the film, `said`, as long as the film:
        /// the music ducked under the voice and the effects less, the voice brought to `speech` and the whole to
        /// `loudness`; then a room's tone at `room` laid under it all, none for nil, the same on every run, and the
        /// whole falling to silence over its last `fade` seconds.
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
            let whole = try Self.lifted { () throws(ITU.R.BS.`1770`.Error) in
                try mix.mixed(music: music, effects: effects, voice: laid, speech: speech, peak: Self.peak, loudness: loudness, ceiling: Self.ceiling)
            }
            var generator = Threefry.Generator(key: Threefry.Key(seed: 58))
            do throws(Signal<Float>.Error) {
                return try mix.roomed(whole, using: &generator).faded(in: 0, out: Cardinal(Self.ticks(fade, rate: whole.rate)))
            } catch {
                throw .signal(error)
            }
        }

        /// The music `mix(music:effects:said:speech:loudness:)` lays, before and after it gives way under the voice.
        public func ducking(
            music: Signal<Float>,
            said laid: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness = Self.speech
        ) throws(Error) -> (open: Signal<Float>, ducked: Signal<Float>) {
            do throws(ITU.R.BS.`1770`.Error) {
                return try Signal<Float>.Mix(depth: Self.ducking).ducking(music: music, voice: laid, speech: speech, peak: Self.peak)
            } catch {
                throw .loudness(error)
            }
        }

        /// The voice and what lies under it as `mix(music:effects:said:speech:loudness:)` adds them, before the whole
        /// is brought to its loudness: one set against the other says where the music covers the voice.
        public func apart(
            music: Signal<Float>,
            effects: Signal<Float>,
            said laid: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness = Self.speech
        ) throws(Error) -> (voice: Signal<Float>, under: Signal<Float>) {
            do throws(ITU.R.BS.`1770`.Error) {
                return try Signal<Float>.Mix(depth: Self.ducking).apart(music: music, effects: effects, voice: laid, speech: speech, peak: Self.peak)
            } catch {
                throw .loudness(error)
            }
        }
    }

    extension Story.Schedule {
        /// How long a theme plays on into the next beat, and how late it comes in after one, in seconds.
        public static var handover: (out: Rational, in: Rational) { (0.6, 0.7) }
        /// How long two levels of one theme cross, in seconds.
        public static var crossfade: Rational { 0.4 }

        /// Computes musical cues for every themed beat run according to `motifs`, in exact seconds of the film, as
        /// the schedule's instants are.
        public func cues(_ motifs: [Theme: Story.Motif]) -> [Sound.Cue<Theme>] {
            let beats = self.beats.layers.map { (beat: $0.content.beat, start: $0.lifetime.lowerBound, end: $0.lifetime.upperBound) }
            let half = Self.crossfade * Rational.half
            var cues: [Sound.Cue<Theme>] = []
            var index = 0
            while index < beats.count {
                guard let theme = beats[index].beat.theme, let motif = motifs[theme] else {
                    index += 1
                    continue
                }
                var last = index
                while last + 1 < beats.count, beats[last + 1].beat.theme == theme {
                    last += 1
                }
                let before = index > 0 ? beats[index - 1].beat.theme : nil
                let runStart = beats[index].start
                let runEnd = beats[last].end
                let start: Rational = index == 0 ? .zero : (before == nil ? runStart : runStart + Self.handover.in)
                let final = last == beats.indices.last
                let end = final ? runEnd : runEnd + Self.handover.out
                let offset: Rational
                switch motif.entry {
                case .restarts(let from):
                    offset = from - start

                case .anchored(let time, let name):
                    let anchorStart = self.index(of: name).map { beats[Int(bitPattern: $0)].start } ?? start
                    offset = time - anchorStart
                }
                var pieceStart = start
                var level = beats[index].beat.mood.gain
                var rise: Rational = index == 0 ? 0.05 : 1.2
                (index...last).forEach { beat in
                    let next = beat + 1 <= last ? beats[beat + 1].beat.mood.gain : nil
                    guard let next, next != level else { return }
                    let boundary = beats[beat + 1].start
                    let pieceEnd = boundary + half
                    cues.append(
                        Sound.Cue(
                            of: theme,
                            at: pieceStart,
                            from: pieceStart + offset,
                            length: pieceEnd - pieceStart,
                            rise: rise,
                            fall: Self.crossfade,
                            gain: motif.gain * level
                        )
                    )
                    pieceStart = boundary - half
                    rise = Self.crossfade
                    level = next
                }
                let fall: Rational = final ? 1.4 : 1.6
                cues.append(
                    Sound.Cue(
                        of: theme,
                        at: pieceStart,
                        from: pieceStart + offset,
                        length: end - pieceStart,
                        rise: rise,
                        fall: fall,
                        gain: motif.gain * level
                    )
                )
                index = last + 1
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
