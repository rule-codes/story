#if Sound
    import ITU_R_BS_1770
    import ITU_R_BS_1770_Signal
    import Story
    import Story_Sound
    import Rate
    import Signal
    import Sound
    import Testing

    @Suite
    struct `Sound Tests` {
        static func tone(_ rate: Rate, seconds: Double, every period: Int) throws -> Signal<Float> {
            let count = Int(seconds * rate.frequency.approximation(as: Double.self))
            return try Signal(rate: rate, channels: [(0..<count).map { $0 % period < period / 2 ? 0.2 : -0.2 }])
        }

        static func stereo(_ signal: Signal<Float>) throws -> Signal<Float> {
            try Signal(rate: signal.rate, channels: [signal.channel(0), signal.channel(0)])
        }

        @Test
        func `an instant of the read is heard where its line is laid`() {
            let schedule = `Schedule Tests`.schedule
            let lines = schedule.voice()
            #expect(!lines.isEmpty)
            for line in lines {
                let later = `Schedule Tests`.s(0.1)
                #expect(schedule.instant(read: line.take.lowerBound + later) == line.at + later)
            }
        }

        @Test
        func `a played score is mixed under the voice as long as the film`() throws {
            let rate = try Rate(16000)
            let schedule = `Schedule Tests`.schedule
            let take = try Self.tone(rate, seconds: 12, every: 64)
            let length = schedule.beats.span?.upperBound ?? 0
            let count = rate.nearest(to: length).clamped(UInt.self)
            var bus = Signal<Float>.Bus(rate: rate, count: Cardinal(count))
            bus.lay(try Self.tone(rate, seconds: Story.seconds(length), every: 40), at: 0, gain: 0.5)
            let music = bus.signal()
            let effects = Signal<Float>.Bus(rate: rate, count: Cardinal(count / 2)).signal()
            let mix = try schedule.mix(music: music, effects: effects, voice: take)
            #expect(mix.count == music.count)
            #expect(mix.channels == 2)
            #expect(try schedule.spoken(take).count == music.count)
        }

        @Test
        func `music cut from tracks is mixed under the voice and brought to the loudness asked`() throws {
            let rate = try Rate(16000)
            let schedule = `Schedule Tests`.schedule
            let take = try Self.tone(rate, seconds: 12, every: 64)
            let tracks: [`Schedule Tests`.Theme: Signal<Float>] = [
                .box: try Self.stereo(try Self.tone(rate, seconds: 60, every: 40)),
                .piano: try Self.stereo(try Self.tone(rate, seconds: 60, every: 30)),
            ]
            let motifs: [`Schedule Tests`.Theme: Story.Motif] = [
                .box: Story.Motif(.restarts(from: 0), duration: 60),
                .piano: Story.Motif(.restarts(from: 0), duration: 60),
            ]
            let mix = try schedule.mix(tracks, motifs: motifs, voice: take, loudness: ITU.R.BS.`1770`.Loudness(-20))
            #expect(abs(try ITU.R.BS.`1770`.Programme(mix).loudness - -20) < 0.5)
        }
    }
#endif
