#if Command
    import Cardinal
    import File_System
    import Numeric
    import Ordinal
    public import Path
    import Rational
    public import Signal
    public import Story
    public import Transcript
    public import Transcript_Heard

    extension Story {
        /// A told film's command line: `Film.Command` of a film laid on its tempo or on its read.
        public enum Command {}
    }

    extension Story.Command {
        static func path(_ text: Swift.String) throws(Error) -> Path {
            do throws(Path.Error) {
                return try Path(validating: text)
            } catch {
                throw .path(error)
            }
        }

        static func bytes(_ path: Path) throws(Error) -> [Byte] {
            do throws(File.System.Read.Full.Error) {
                return try File(path).read.bytes()
            } catch {
                throw .read(error)
            }
        }

        /// What the file at `path` heard, or nil where there is none.
        public static func heard(_ path: Path) throws(Error) -> Transcript.Heard? {
            guard File(path).stat.exists else { return nil }
            let bytes = try bytes(path)
            do throws(Transcript.Heard.Error) {
                return try Transcript.Heard(json: bytes)
            } catch {
                throw .transcript(error)
            }
        }
    }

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

        /// The lines of a review that say where each effect begins and how far it lies under the voice there:
        /// `effects` and `voice` as the mix adds them, the effects alone. An effect begins where the effects' level,
        /// taken every hundredth of a second, comes up out of silence or rises fourfold in power within eight
        /// hundredths, no sooner than `apart` seconds after the one before. Each line gives the second it begins
        /// at; its level over its first three tenths of a second and the voice's over the same stretch, in dB
        /// against full scale, a silent voice having none; how far its left channel lies over its right, in dB;
        /// and the frequency at which it is strongest there, found to a cycle between 200 and 8000 cycles a
        /// second, which for a hiss says little and for a bell says its pitch. A sound that swells is still one
        /// sound: it begins once, where it comes up out of silence.
        public static func effects(_ effects: Signal<Float>, under voice: Signal<Float>, apart: Double = 0.15) -> [Swift.String] {
            let hertz = effects.rate.frequency.approximation(as: Double.self)
            let hop = Swift.max(1, Int((hertz / 100).rounded()))
            func channels(_ signal: Signal<Float>) -> [[Float]] {
                (0..<Int(bitPattern: signal.channels)).map { signal.channel(Ordinal(UInt($0))) }
            }
            /// The mean power of each hundredth of a second of `samples`.
            func powers(_ samples: [Float]) -> [Double] {
                (0..<(samples.count / hop)).map { window in
                    samples[(window * hop)..<((window + 1) * hop)].reduce(0.0) { $0 + Double($1) * Double($1) } / Double(hop)
                }
            }
            func mean(_ powers: ArraySlice<Double>) -> Double {
                powers.isEmpty ? 0 : powers.reduce(0, +) / Double(powers.count)
            }
            func level(_ power: Double) -> Swift.String {
                power > 1e-12 ? "\(decimals(10 * Double.log10(power), 1)) dB" : "silent"
            }
            /// The power of `samples` at `frequency`, by Goertzel's sum.
            func power(_ samples: ArraySlice<Float>, at frequency: Double) -> Double {
                let coefficient = 2 * Double.cos(2 * Double.pi * frequency / hertz)
                var (first, second) = (0.0, 0.0)
                for sample in samples { (first, second) = (Double(sample) + coefficient * first - second, first) }
                return first * first + second * second - coefficient * first * second
            }
            let sides = channels(effects)
            let middle = sides.first.map { first in first.indices.map { tick in sides.reduce(Float(0)) { $0 + $1[tick] } / Float(sides.count) } } ?? []
            let heard = powers(middle)
            let apiece = sides.map(powers)
            let said = powers(channels(voice).first ?? [])
            let floor = 1e-7
            var lines: [Swift.String] = []
            var last = -1000
            for window in heard.indices where heard[window] > floor && window - last >= Int(apart * 100) {
                let before = heard[Swift.max(0, window - 8)..<window].max() ?? 0
                guard before <= floor || heard[window] > 4 * before else { continue }
                guard before <= floor || window - last >= 30 else { continue }
                last = window
                let stretch = window..<Swift.min(window + 30, heard.count)
                var line = "effect\t\(decimals(Double(window) / 100, 2)) s\t\(level(mean(heard[stretch]))), voice \(level(mean(said[stretch.clamped(to: said.indices)])))"
                if apiece.count == 2, mean(apiece[1][stretch]) > 0, mean(apiece[0][stretch]) > 0 {
                    line += ", left \(decimals(10 * Double.log10(mean(apiece[0][stretch]) / mean(apiece[1][stretch])), 1)) dB over right"
                }
                let samples = middle[(stretch.lowerBound * hop)..<(stretch.upperBound * hop)]
                var (strongest, most, frequency) = (0.0, 0.0, 200.0)
                while frequency <= 8000 {
                    let found = power(samples, at: frequency)
                    if found > most { (strongest, most) = (frequency, found) }
                    frequency *= 1.0025
                }
                let near = stride(from: strongest * 0.995, through: strongest * 1.005, by: 0.5).max { power(samples, at: $0) < power(samples, at: $1) } ?? strongest
                lines.append(line + ", strongest at \(decimals(near, 0)) Hz")
            }
            return ["effects\t\(lines.count) begin"] + lines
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
