#if Command
    import Cardinal
    import File_System
    import Film
    import Film_Command
    import Numeric
    import Ordinal
    public import Path
    import Rational
    public import Signal
    public import Story
    public import Transcript
    public import Transcript_Heard

    extension Story {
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
        public static var cover: Signal<Float>.Decibel { 6 }

        public static func level(of voice: Signal<Float>, over under: Signal<Float>) throws(Signal<Float>.Error) -> [Swift.String] {
            let hop = Cardinal(UInt(Swift.max(1, voice.rate.nearest(to: 0.05)?.exactly(Int.self) ?? 1)))
            let step = Double(Int(bitPattern: hop)) / voice.rate.frequency.approximation(as: Double.self)
            let levels = try voice.level(over: under, from: 300, to: 3400, every: hop, within: 15)
            var both = levels.compactMap { $0.map { Double($0.value) } }
            both.sort()
            guard !both.isEmpty else { return ["voice over music\tnothing under the voice"] }
            let least = Double(cover.value)
            let under = both.prefix { $0 < least }.count
            return [
                "voice over music\t\(Film::Film.Command.decimals(both[both.count / 2], 1)) dB typical, \(Film::Film.Command.decimals(both[both.count / 10], 1)) dB lowest tenth, "
                    + "\(Film::Film.Command.decimals(Double(under) * step, 1)) s of \(Film::Film.Command.decimals(Double(both.count) * step, 1)) s under \(Film::Film.Command.decimals(least, 0)) dB (300-3400 Hz)"
            ]
        }

        public static func effects(
            _ effects: Signal<Float>,
            under voice: Signal<Float>,
            apart: Double = 0.15
        ) throws(Signal<Float>.Error) -> [Swift.String] {
            let hertz = effects.rate.frequency.approximation(as: Double.self)
            let hop = Swift.max(1, Int((hertz / 100).rounded()))
            func powers(_ samples: [Float]) -> [Double] {
                (0..<(samples.count / hop)).map { window in
                    samples[(window * hop)..<((window + 1) * hop)].reduce(0.0) { $0 + Double($1) * Double($1) } / Double(hop)
                }
            }
            func mean(_ powers: ArraySlice<Double>) -> Double {
                powers.isEmpty ? 0 : powers.reduce(0, +) / Double(powers.count)
            }
            func level(_ power: Double) -> Swift.String {
                power > 1e-12 ? "\(Film::Film.Command.decimals(10 * Double.log10(power), 1)) dB" : "silent"
            }
            func power(_ samples: ArraySlice<Float>, at frequency: Double) -> Double {
                let coefficient = 2 * Double.cos(2 * Double.pi * frequency / hertz)
                var (first, second) = (0.0, 0.0)
                for sample in samples { (first, second) = (Double(sample) + coefficient * first - second, first) }
                return first * first + second * second - coefficient * first * second
            }
            let sides = try (0..<Int(bitPattern: effects.channels)).map { (side: Int) throws(Signal<Float>.Error) in try effects.channel(Ordinal(UInt(side))) }
            let middle = sides.first.map { first in first.indices.map { tick in sides.reduce(Float(0)) { $0 + $1[tick] } / Float(sides.count) } } ?? []
            let heard = powers(middle)
            let apiece = sides.map(powers)
            let said = powers(try voice.channel(0))
            let floor = 1e-7
            var lines: [Swift.String] = []
            var last = -1000
            for window in heard.indices where heard[window] > floor && window - last >= Int(apart * 100) {
                let before = heard[Swift.max(0, window - 8)..<window].max() ?? 0
                guard before <= floor || heard[window] > 4 * before else { continue }
                guard before <= floor || window - last >= 30 else { continue }
                last = window
                let stretch = window..<Swift.min(window + 30, heard.count)
                var line = "effect\t\(Film::Film.Command.decimals(Double(window) / 100, 2)) s\t\(level(mean(heard[stretch]))), voice \(level(mean(said[stretch.clamped(to: said.indices)])))"
                if apiece.count == 2, mean(apiece[1][stretch]) > 0, mean(apiece[0][stretch]) > 0 {
                    line += ", left \(Film::Film.Command.decimals(10 * Double.log10(mean(apiece[0][stretch]) / mean(apiece[1][stretch])), 1)) dB over right"
                }
                let samples = middle[(stretch.lowerBound * hop)..<(stretch.upperBound * hop)]
                var (strongest, most, frequency) = (0.0, 0.0, 200.0)
                while frequency <= 8000 {
                    let found = power(samples, at: frequency)
                    if found > most { (strongest, most) = (frequency, found) }
                    frequency *= 1.0025
                }
                let near = stride(from: strongest * 0.995, through: strongest * 1.005, by: 0.5).max { power(samples, at: $0) < power(samples, at: $1) } ?? strongest
                lines.append(line + ", strongest at \(Film::Film.Command.decimals(near, 0)) Hz")
            }
            return ["effects\t\(lines.count) begin"] + lines
        }

        public static func lost(_ script: Transcript.Script, clear: Transcript, mixed: Transcript) -> [Swift.String] {
            let alone = Transcript.Alignment(script, to: clear)
            let lost = alone.lost(in: Transcript.Alignment(script, to: mixed))
            let heard = alone.words.count { $0.heard != nil }
            var lines: [Swift.String] = []
            lines.reserveCapacity(lost.count + 1)
            lines.append("lost\t\(lost.count) of the \(heard) words heard in the voice alone, of \(script.words.count) in the script")
            for word in lost {
                lines.append("lost\t\(Film::Film.Command.decimals(word.heard?.span.lowerBound.approximation ?? 0, 2)) s\t\(word.script.text)")
            }
            return lines
        }
    }
#endif
