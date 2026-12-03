#if Command
    import Rate
    import Signal
    import Story
    import Story_Command
    import Testing

    @Suite
    struct `Clear Tests` {
        /// Two seconds at 16 kHz: silence but for a square wave of `frequency` from `start` for a quarter of a
        /// second, at `left` and `right` of full scale.
        static func tone(_ frequency: Double, from start: Double, left: Float, right: Float) throws -> Signal<Float> {
            let samples = (0..<32_000).map { tick -> Float in
                let time = Double(tick) / 16_000
                guard time >= start, time < start + 0.25 else { return 0 }
                return Int(2 * frequency * (time - start)) % 2 == 0 ? 1 : -1
            }
            return try Signal(rate: try Rate(16_000), channels: [samples.map { left * $0 }, samples.map { right * $0 }])
        }

        @Test
        func `each effect is found where it begins, with its level, its side and its pitch`() throws {
            let effects = try Self.tone(1_000, from: 0.5, left: 0.1, right: 0.05).mixed(with: try Self.tone(500, from: 1.2, left: 0.02, right: 0.02), at: 0)
            let voice = try Self.tone(250, from: 1.2, left: 0.5, right: 0.5)
            let lines = Story.Command.effects(effects, under: voice)
            #expect(lines.count == 3)
            #expect(lines.first == "effects\t2 begin")
            // The first is alone, 6 dB louder on the left; the second is in the middle, 34 dB under a voice.
            #expect(lines.dropFirst().first?.hasPrefix("effect\t0.50 s\t") == true)
            #expect(lines.dropFirst().first?.contains("voice silent, left 6.0 dB over right, strongest at 1000 Hz") == true)
            #expect(lines.last?.hasPrefix("effect\t1.20 s\t") == true)
            #expect(lines.last?.contains("left 0.0 dB over right, strongest at 500 Hz") == true)
        }
    }
#endif
