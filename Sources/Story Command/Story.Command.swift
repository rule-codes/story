#if Command
    import Cardinal
    import File_System
    import Film
    import Film_Command
    import Numeric
    import Ordinal
    public import Path
    import Rate
    import Rational
    public import Signal
    import Sound_AVFoundation
    import Sound_File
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

        static func take(_ path: Path) throws(Error) -> Signal<Float> {
            do {
                #if canImport(AVFoundation)
                    return try Signal<Float>(decoding: path, rate: try Rate(48000))
                #else
                    return try Signal<Float>(reading: path)
                #endif
            } catch {
                throw .sound(error)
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

        private static let step: Rational = 0.05
        private static let window: Rational = 0.01

        public static func level(of voice: Signal<Float>, over under: Signal<Float>) throws(Signal<Float>.Error) -> [Swift.String] {
            let hop = Cardinal(Swift.max(1, voice.rate.nearest(to: Self.step).clamped(UInt.self)))
            let step = Double(Int(bitPattern: hop)) / voice.rate.frequency.approximation(as: Double.self)
            let levels = try voice.level(over: under, from: 300, to: 3400, every: hop, within: 15)
            var both = levels.compactMap { $0.map { Double($0.value) } }
            both.sort()
            guard let typical = both.dropFirst(both.count / 2).first, let lowest = both.dropFirst(both.count / 10).first else { return ["voice over music\tnothing under the voice"] }
            let least = Double(cover.value)
            let under = both.prefix { $0 < least }.count
            return [
                "voice over music\t\(Film::Film.Command.decimals(typical, 1)) dB typical, \(Film::Film.Command.decimals(lowest, 1)) dB lowest tenth, "
                    + "\(Film::Film.Command.decimals(Double(under) * step, 1)) s of \(Film::Film.Command.decimals(Double(both.count) * step, 1)) s under \(Film::Film.Command.decimals(least, 0)) dB (300-3400 Hz)"
            ]
        }

        public static func effects(
            _ effects: Signal<Float>,
            under voice: Signal<Float>,
            apart: Double = 0.15
        ) throws(Signal<Float>.Error) -> [Swift.String] {
            let hertz = effects.rate.frequency.approximation(as: Double.self)
            let hop = Swift.min(Swift.max(1, effects.rate.nearest(to: Self.window).clamped(Int.self)), .max / 30)
            func powers(_ samples: [Float]) -> [Double] {
                var powers: [Double] = []
                powers.reserveCapacity(samples.count / hop)
                var rest = samples[...]
                while rest.count >= hop {
                    powers.append(rest.prefix(hop).reduce(0.0) { $0 + Double($1) * Double($1) } / Double(hop))
                    rest = rest.dropFirst(hop)
                }
                return powers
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
            let sides = try (0..<UInt(effects.channels)).map { (side: UInt) throws(Signal<Float>.Error) in try effects.channel(Ordinal(side)) }
            let wide = Swift.max(1, sides.count)
            var middle: [Float] = []
            middle.reserveCapacity(effects.samples.count / wide)
            var frames = effects.samples[...]
            while !frames.isEmpty {
                middle.append(frames.prefix(wide).reduce(Float(0)) { $0 + $1 } / Float(wide))
                frames = frames.dropFirst(wide)
            }
            let heard = powers(middle)
            let apiece = sides.map(powers)
            let said = powers(try voice.channel(0))
            let floor = 0x1p-23
            var lines: [Swift.String] = []
            let gap = (apart * 100).rounded(.towardZero)
            var last: Double?
            var rest = middle.dropLast(middle.count % hop)
            for (window, sounds) in heard.enumerated() {
                let samples = rest.prefix(30 * hop)
                rest = rest.dropFirst(hop)
                guard sounds > floor, last.map({ Double(window) - $0 >= gap }) ?? true else { continue }
                let before = heard.prefix(window).suffix(8).max() ?? 0
                guard before <= floor || sounds > 4 * before else { continue }
                guard before <= floor || last.map({ Double(window) - $0 >= 30 }) == true else { continue }
                last = Double(window)
                func average(_ powers: [Double]) -> Double { mean(powers.dropFirst(window).prefix(30)) }
                var line = "effect\t\(Film::Film.Command.decimals(Double(window) / 100, 2)) s\t\(level(average(heard))), voice \(level(average(said)))"
                if apiece.count == 2, let left = apiece.first.map(average), let right = apiece.last.map(average), left > 0, right > 0 {
                    line += ", left \(Film::Film.Command.decimals(10 * Double.log10(left / right), 1)) dB over right"
                }
                var (strongest, most, frequency) = (0.0, 0.0, 200.0)
                while frequency <= 8000 {
                    let found = power(samples, at: frequency)
                    if found > most { (strongest, most) = (frequency, found) }
                    frequency *= 1.0025
                }
                var near = (frequency: strongest, power: 0.0)
                frequency = strongest * 0.995
                while frequency <= strongest * 1.005 {
                    let found = power(samples, at: frequency)
                    if found > near.power { near = (frequency, found) }
                    frequency += 0.5
                }
                lines.append(line + ", strongest at \(Film::Film.Command.decimals(near.frequency, 0)) Hz")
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
            for case (let heard?, let said) in lost.lazy.map({ ($0.heard, $0.script.text) }) {
                lines.append("lost\t\(Film::Film.Command.decimals(heard.span.lowerBound.approximation, 2)) s\t\(said)")
            }
            return lines
        }
    }
#endif
