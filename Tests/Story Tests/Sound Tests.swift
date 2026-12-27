#if Sound
    import ITU_R_BS_1770
    import ITU_R_BS_1770_Signal
    import Story
    import Story_Sound
    import IETF_RFC_5646
    import Rate
    import Signal
    import Sound
    import Tempo
    import Testing

    @Suite
    struct `Sound Tests` {
        static let brief = Story.Schedule(
            Story.Screenplay<Int, `Schedule Tests`.Theme>(tempo: Tempo.minute(60), beats: [Story.Beat("one", scene: 1, theme: .box)]),
            words: Story.Words(.nl, ["one": "A b."]),
            voice: Story.Voice(["one": [0..<2]])
        )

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
            let rate = try Rate(4000)
            let schedule = Self.brief
            let take = try Self.tone(rate, seconds: 2, every: 16)
            let length = schedule.beats.span?.upperBound ?? 0
            let count = rate.nearest(to: length).clamped(UInt.self)
            var bus = Signal<Float>.Bus(rate: rate, count: Cardinal(count))
            bus.lay(try Self.tone(rate, seconds: Story.seconds(length), every: 10), at: 0, gain: 0.5)
            let music = bus.signal()
            let effects = Signal<Float>.Bus(rate: rate, count: Cardinal(count / 2)).signal()
            let mix = try schedule.mix(music: music, effects: effects, voice: take)
            #expect(mix.count == music.count)
            #expect(mix.channels == 2)
            #expect(try schedule.spoken(take).count == music.count)
        }

        static func played(_ rate: Rate) throws -> (music: Signal<Float>, effects: Signal<Float>, take: Signal<Float>) {
            let length = Self.brief.length
            let count = rate.nearest(to: length).clamped(UInt.self)
            var bus = Signal<Float>.Bus(rate: rate, count: Cardinal(count))
            bus.lay(try Self.tone(rate, seconds: Story.seconds(length), every: 10), at: 0, gain: 0.5)
            let effects = Signal<Float>.Bus(rate: rate, count: Cardinal(count)).signal()
            return (bus.signal(), effects, try Self.tone(rate, seconds: 2, every: 16))
        }

        static func rootMeanSquare(_ samples: ArraySlice<Float>) -> Float {
            (samples.reduce(0) { $0 + $1 * $1 } / Float(Swift.max(samples.count, 1))).squareRoot()
        }

        @Test
        func `a played film's whole sound falls to silence over its last second and a half`() throws {
            let rate = try Rate(4000)
            let played = try Self.played(rate)
            let mix = try Self.brief.mix(music: played.music, effects: played.effects, voice: played.take, room: nil)
            #expect(Story.Schedule<Int, `Schedule Tests`.Theme>.fade == 1.5)
            let left = try mix.channel(0)
            let end = left.count
            #expect(abs(left[end - 1]) < 1e-4)
            #expect(Self.rootMeanSquare(left[(end - 200)..<end]) < 0.1 * Self.rootMeanSquare(left[(end - 8_200)..<(end - 8_000)]))
        }

        @Test
        func `a played film lies over a room's quiet tone, the same on every run`() throws {
            let rate = try Rate(4000)
            let played = try Self.played(rate)
            let schedule = Self.brief
            let bare = try schedule.mix(music: played.music, effects: played.effects, voice: played.take, room: nil, fade: 0)
            let roomed = try schedule.mix(music: played.music, effects: played.effects, voice: played.take, fade: 0)
            #expect(roomed == (try schedule.mix(music: played.music, effects: played.effects, voice: played.take, fade: 0)))
            let tone = zip(roomed.samples, bare.samples).map { $0 - $1 }
            let level = Self.rootMeanSquare(tone[...])
            #expect(abs(level / Story.Schedule<Int, `Schedule Tests`.Theme>.room.amplitude - 1) < 0.01)
        }

        @Test
        func `music cut from tracks is mixed under the voice and brought to the loudness asked`() throws {
            let rate = try Rate(4000)
            let schedule = Self.brief
            let take = try Self.tone(rate, seconds: 2, every: 16)
            let tracks: [`Schedule Tests`.Theme: Signal<Float>] = [
                .box: try Self.stereo(try Self.tone(rate, seconds: 5, every: 10)),
                .piano: try Self.stereo(try Self.tone(rate, seconds: 5, every: 8)),
            ]
            let motifs: [`Schedule Tests`.Theme: Story.Motif] = [
                .box: Story.Motif(.restarts(from: 0), duration: 60),
                .piano: Story.Motif(.restarts(from: 0), duration: 60),
            ]
            let mix = try schedule.mix(tracks, motifs: motifs, voice: take, loudness: ITU.R.BS.`1770`.Loudness(-20))
            #expect(abs(try ITU.R.BS.`1770`.Programme(mix).loudness - -20) < 0.5)
        }

        @Test
        func `sound no loudness can be measured of is refused, and so is a voice or a track that does not fit the rest`() throws {
            typealias Refused = Story.Schedule<Int, `Schedule Tests`.Theme>.Error
            let schedule = `Schedule Tests`.schedule
            let motifs: [`Schedule Tests`.Theme: Story.Motif] = [.box: Story.Motif(.restarts(from: 0), duration: 60)]
            let slow = try Signal<Float>(rate: try Rate(1), channels: 2, count: 30, repeating: 0.1)
            let unmeasured = Refused.loudness(.programme(.rate(1)))
            #expect(throws: unmeasured) { try schedule.mix([.box: slow], motifs: motifs, voice: slow) }
            #expect(throws: unmeasured) { try schedule.ducking([.box: slow], motifs: motifs, voice: slow) }
            #expect(throws: unmeasured) { try schedule.mix(music: slow, effects: slow, voice: slow) }
            #expect(throws: unmeasured) { try schedule.ducking(music: slow, said: slow) }
            #expect(throws: unmeasured) { try schedule.apart(music: slow, effects: slow, said: slow) }
            let take = try Self.tone(try Rate(4000), seconds: 2, every: 16)
            #expect(throws: Refused.signal(.rate)) { try schedule.mix([.box: slow], motifs: motifs, voice: take) }
            let wide = try Signal<Float>(rate: take.rate, channels: 3, count: take.count, repeating: 0.1)
            #expect(throws: Refused.signal(.channels)) { try schedule.mix(music: take, effects: take, voice: wide) }
        }
    }
#endif
