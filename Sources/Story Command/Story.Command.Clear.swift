#if Command
    import Cardinal
    import Rational
    public import Signal
    public import Story
    public import Transcript

    extension Story.Command {
        /// How far the voice must lie over what is under it, between 300 and 3400 cycles a second, for the
        /// line of a review to count a moment as over it.
        public static var cover: Signal<Float>.Decibel { 6 }

        /// The line of a review that says how far `voice` lies over `under`, the two as the mix adds them, in
        /// the band speech is understood from: every twentieth of a second where the voice lies within 15 dB of
        /// its own typical level, so a breath and the tail of a word are not counted. It gives the typical
        /// level, the lowest tenth, and how many seconds lie under `cover`. It does not say where a word is
        /// lost: `lost` does, from what is heard.
        public static func level(of voice: Signal<Float>, over under: Signal<Float>) -> [Swift.String] {
            let hop = Cardinal(UInt(Swift.max(1, voice.rate.nearest(to: 0.05).exactly(Int.self) ?? 1)))
            let step = Double(Int(bitPattern: hop)) / voice.rate.frequency.approximation(as: Double.self)
            let both = voice.level(over: under, from: 300, to: 3400, every: hop, within: 15).compactMap { $0.map { Double($0.value) } }.sorted()
            guard !both.isEmpty else { return ["voice over music\tnothing under the voice"] }
            let least = Double(cover.value)
            let under = both.prefix { $0 < least }.count
            return [
                "voice over music\t\(decimals(both[both.count / 2], 1)) dB typical, \(decimals(both[both.count / 10], 1)) dB lowest tenth, "
                    + "\(decimals(Double(under) * step, 1)) s of \(decimals(Double(both.count) * step, 1)) s under \(decimals(least, 0)) dB (300-3400 Hz)"
            ]
        }

        /// The lines of a review that name the words the mix loses: those of `script` heard in the voice alone,
        /// `clear`, and not heard, or heard only as a slip, in the mix, `mixed`; each with the second it is said at.
        public static func lost(_ script: Transcript.Script, clear: Transcript, mixed: Transcript) -> [Swift.String] {
            let alone = Transcript.Alignment(script, to: clear)
            let lost = alone.lost(in: Transcript.Alignment(script, to: mixed))
            let heard = alone.words.count { $0.heard != nil }
            return ["lost\t\(lost.count) of the \(heard) words heard in the voice alone, of \(script.words.count) in the script"]
                + lost.map { word in
                    "lost\t\(decimals(word.heard?.span.lowerBound.approximation ?? 0, 2)) s\t\(word.script.text)"
                }
        }

        /// A number written with `places` decimals.
        static func decimals(_ value: Double, _ places: Int) -> Swift.String {
            guard value.isFinite else { return value < 0 ? "-inf" : "inf" }
            var scale = 1.0
            for _ in 0..<places { scale *= 10 }
            let whole = (abs(value) * scale).rounded()
            let integer = Int(whole / scale)
            let sign = value < 0 && whole > 0 ? "-" : ""
            guard places > 0 else { return sign + "\(integer)" }
            let fraction = Swift.String(Int(whole - Double(integer) * scale))
            return sign + "\(integer)." + Swift.String(repeating: "0", count: Swift.max(places - fraction.count, 0)) + fraction
        }
    }
#endif
