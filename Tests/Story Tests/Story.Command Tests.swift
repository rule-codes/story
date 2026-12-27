#if Command
    import Cardinal
    import File_System
    import Film
    import Film_Command
    import IETF_RFC_5646
    import ISO_14496_22_Test_Support
    import Path
    import Picture
    import Rate
    import Rational
    import Signal
    import Sound_File
    import Story
    import Story_Command
    import Story_Sound
    import Synchronization
    import Testing
    import Titling
    import Transcript
    import Transcript_Heard

    @Suite
    struct `Story.Command Tests` {
        static func signal(_ amplitude: Float, seconds: Double, rate: Int = 1_000) throws -> Signal<Float> {
            let count = Int(seconds * Double(rate))
            let half = rate < 48_000 ? 5 : 24
            return try Signal(rate: try Rate(Integer(rate)), channels: [(0..<count).map { $0 / half % 2 == 0 ? amplitude : -amplitude }])
        }

        static func temporary(_ name: Swift.String) throws -> Swift.String {
            Swift.String(try File.Path.Temporary.directory / "story-command-tests-\(name)")
        }

        static func write(_ bytes: [Byte], _ path: Swift.String) throws {
            try File(try Path(validating: path)).write.atomic(bytes.span)
        }

        static var schedule: Story.Schedule<Story.Scene, Int> { `Story.Film Tests`.Read().schedule(heard: nil) }

        static let heard = Transcript.Heard(Transcript(`Story.Film Tests`.paragraph))

        @Test
        func `the words heard are read from their file, and a file that is not there is none`() throws {
            let missing = try Path(validating: try Self.temporary("missing.json"))
            #expect(try Story.Command.heard(missing) == nil)
            let kept = try Self.temporary("read.json")
            try Self.write(Self.heard.json, kept)
            #expect(try Story.Command.heard(try Path(validating: kept))?.transcript.words.map(\.text) == ["A", "b."])
            let broken = try Self.temporary("broken.json")
            try Self.write([], broken)
            #expect(throws: Story.Command.Error.self) { try Story.Command.heard(try Path(validating: broken)) }
            let folder = try File.Path.Temporary.directory
            #expect { try Story.Command.heard(folder) } throws: { error in
                if case .read = error as? Story.Command.Error { true } else { false }
            }
        }

        @Test
        func `the voice over the music is said in decibels, or that nothing is under it`() throws {
            let voice = try Self.signal(0.5, seconds: 2, rate: 48_000)
            let under = try Self.signal(0.25, seconds: 2, rate: 48_000)
            let level = try Story.Command.level(of: voice, over: under)
            #expect(level == ["voice over music\t6.0 dB typical, 6.0 dB lowest tenth, 0.0 s of 2.0 s under 6 dB (300-3400 Hz)"])
            #expect(try Story.Command.level(of: voice, over: try Self.signal(0, seconds: 2, rate: 48_000)) == ["voice over music\tnothing under the voice"])
        }

        @Test
        func `the lowest tenth of the voice is what it falls to, whenever it does`() throws {
            let samples = try Self.signal(0.5, seconds: 1.5, rate: 48_000).channel(0) + Self.signal(0.25, seconds: 0.5, rate: 48_000).channel(0)
            let voice = try Signal<Float>(rate: try Rate(48_000), channels: [samples])
            let level = try Story.Command.level(of: voice, over: try Self.signal(0.25, seconds: 2, rate: 48_000))
            #expect(level == ["voice over music\t6.0 dB typical, 0.0 dB lowest tenth, 0.5 s of 2.0 s under 6 dB (300-3400 Hz)"])
        }

        static func sound(_ bursts: [(over: Range<Double>, level: Float, hertz: Double)], sides: [Float] = [1], seconds: Double = 2) throws -> Signal<Float> {
            let samples = (0..<Int(seconds * 16_000)).map { tick -> Float in
                let second = Double(tick) / 16_000
                guard let burst = bursts.first(where: { $0.over.contains(second) }) else { return 0 }
                return burst.level * Float(Double.sin(2 * Double.pi * burst.hertz * second))
            }
            return try Signal(rate: try Rate(16_000), channels: sides.map { side in samples.map { $0 * side } })
        }

        @Test
        func `each effect is said with its instant, its level beside the voice, its side and its strongest tone`() throws {
            let effects = try Self.sound([(0.5..<0.8, 0.5, 1000), (1.9..<2, 0.5, 2000)], sides: [1, 0.5])
            let voice = try Self.sound([(0..<1, 0.1, 500)])
            #expect(
                try Story.Command.effects(effects, under: voice) == [
                    "effects\t2 begin",
                    "effect\t0.50 s\t-11.5 dB, voice -23.0 dB, left 6.0 dB over right, strongest at 1000 Hz",
                    "effect\t1.90 s\t-11.5 dB, voice silent, left 6.0 dB over right, strongest at 2000 Hz",
                ]
            )
        }

        @Test
        func `an effect that swells is another once it is a while after the last, and one from the start is heard`() throws {
            let effects = try Self.sound([(0..<0.2, 0.05, 1000), (0.2..<0.3, 0.5, 1000), (1..<1.4, 0.05, 1000), (1.4..<1.5, 0.5, 1000)])
            let lines = try Story.Command.effects(effects, under: try Self.sound([], seconds: 0.5))
            #expect(lines.compactMap { $0.split(separator: "\t").dropFirst().first } == ["3 begin", "0.00 s", "1.00 s", "1.40 s"])
            #expect(lines.dropFirst().allSatisfy { $0.contains("voice silent, strongest at 1000 Hz") })
        }

        @Test
        func `an effect out of what is just too soft to hear is one, however little louder it is`() throws {
            let samples = (0..<16_000).map { tick -> Float in tick < 8_000 && !tick.isMultiple(of: 2) ? 0 : 0x1p-11 }
            let effects = try Signal<Float>(rate: try Rate(16_000), channels: [samples])
            #expect(try Story.Command.effects(effects, under: effects).first == "effects\t1 begin")
        }

        @Test(arguments: [Double.nan, .infinity])
        func `effects never far enough apart are the first alone`(apart: Double) throws {
            let effects = try Self.sound([(0.5..<0.6, 0.5, 1000), (1.9..<2, 0.5, 2000)])
            #expect(try Story.Command.effects(effects, under: effects, apart: apart).first == "effects\t1 begin")
        }

        @Test
        func `effects at a rate no window of a hundredth fits are none`() throws {
            let rate = try Rate(Rational(Integer(Int.max)) * 1000)
            let sound = try Signal<Float>(rate: rate, channels: [[0.5, -0.5, 0.5]])
            #expect(try Story.Command.effects(sound, under: sound) == ["effects\t0 begin"])
        }

        @Test
        func `a word heard in the voice alone and not in the mix is listed with its instant`() {
            let script = Transcript.Script("A b.")
            let clear = Transcript(`Story.Film Tests`.paragraph)
            let mixed = Transcript([`Story.Film Tests`.paragraph[0]])
            #expect(
                Story.Command.lost(script, clear: clear, mixed: mixed)
                    == ["lost\t1 of the 2 words heard in the voice alone, of 2 in the script", "lost\t0.90 s\tb."]
            )
        }

        @Test
        func `a language the film is not told in is refused, with the ones it is`() throws {
            let film = `Story.Film Tests`.Read()
            #expect(try film.words(language: nil) == film.words)
            #expect(try film.words(language: "en") == film.translations[0])
            #expect(throws: Story.Command.Error.self) { try film.words(language: "fr") }
            #expect(throws: Story.Command.Error.self) { try film.words(language: "not a tag") }
        }

        @Test
        func `a film told as it is read is laid on what was heard, and refused without it`() throws {
            let film = `Story.Film Tests`.Read()
            let heard = Self.heard
            #expect(try film.laid(heard).length == film.recorded(heard)?.length)
            #expect(throws: Story.Command.Error.self) { try film.laid(nil) }
            let twice = Story.Words(.nl, ["one": "{start} A {start} b."])
            #expect(throws: Story.Command.Error.self) { try film.recorded(heard, words: twice) }
            #expect { try film.laid(Transcript.Heard(Transcript([`Story.Film Tests`.paragraph[1]]))) } throws: { error in
                if case .timing(.missing) = error as? Story.Command.Error { true } else { false }
            }
        }

        @Test
        func `a film told in tempo is laid by the voice heard, and by an estimate without it`() throws {
            let film = `Story.Film Tests`.Tale()
            let estimated = film.voice(nil)
            #expect(estimated == Story.Voice(estimating: film.words.script(film.keys)))
            #expect(film.voice(Transcript(`Story.Film Tests`.paragraph)) != estimated)
            #expect(try film.laid(nil).length == film.schedule(heard: nil).length)
        }

        @Test
        func `an error from a sound closure is one of sound, and a command's own stays as it is`() async throws {
            struct Broken: Swift.Error {}
            let failing = Story.Command.Sounding<Int>(
                mix: { _ throws(any Swift.Error) in throw Broken() },
                ducked: { _ throws(any Swift.Error) in throw Story.Command.Error.tempo },
                apart: { _ throws(any Swift.Error) in throw Broken() },
                effects: { _ throws(any Swift.Error) in throw Broken() }
            )
            let told = Story.Command.Told<Int>(
                schedule: Self.schedule,
                read: nil,
                voice: try Self.signal(0, seconds: 1),
                tracks: [],
                caching: .cached
            )
            func broke(_ error: Story.Command.Error?) -> Bool {
                switch error {
                case .sound(let reason), .hearing(let reason): reason is Broken
                default: false
                }
            }
            func thrown(_ make: () async throws(Story.Command.Error) -> Void) async -> Story.Command.Error? {
                do throws(Story.Command.Error) {
                    try await make()
                    return nil
                } catch {
                    return error
                }
            }
            #expect(broke(await thrown { () async throws(Story.Command.Error) in _ = try await failing.mix(told) }))
            #expect(await thrown { () async throws(Story.Command.Error) in _ = try await failing.ducked(told) }.map { if case .tempo = $0 { true } else { false } } == true)
            #expect(broke(await thrown { () async throws(Story.Command.Error) in _ = try await failing.apart(told) }))
            #expect(broke(await thrown { () async throws(Story.Command.Error) in _ = try await failing.effects?(told) }))
        }

        @Test(.timeLimit(.minutes(1)))
        func `a hearing gives what it hears, and its failure as one of hearing`() async throws {
            struct Deaf: Swift.Error {}
            let sound = try Self.signal(0, seconds: 1)
            let heard = Story.Command.Hearing { _, _ in Transcript(`Story.Film Tests`.paragraph) }
            #expect(try await heard.heard(sound, .nl).words.count == 2)
            let deaf = Story.Command.Hearing { _, _ throws(Deaf) in throw Deaf() }
            do throws(Story.Command.Error) {
                _ = try await deaf.heard(sound, .nl)
                Issue.record("nothing was thrown")
            } catch {
                guard case .hearing(let reason) = error else {
                    Issue.record("not a hearing failure")
                    return
                }
                #expect(reason is Deaf)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `the command hears a take once, into the file it is asked to`() async throws {
            let film = `Story.Film Tests`.Tale()
            let hearing = Story.Command.Hearing { _, _ in Transcript([]) }
            let kept = try Self.temporary("kept.json")
            try Self.write(Self.heard.json, kept)
            #expect(try await film.heard(Film::Film.Command.Request(), by: hearing) == nil)
            let take = try Self.temporary("take.wav")
            #expect(try await film.heard(Film::Film.Command.Request(settings: ["heard=\(kept)", "voice=\(take)"]), by: hearing) == nil)
            #expect(try Story.Command.heard(try Path(validating: kept))?.transcript.words.count == 2)
            let unheard = try Self.temporary("unheard.json")
            await #expect(throws: Story.Command.Error.self) {
                try await film.heard(
                    Film::Film.Command.Request(settings: ["heard=\(unheard)", "voice=\(take)"]),
                    by: hearing
                )
            }
        }

        static func style(_ face: ISO.`14496`.`22`.FontFile, _: Motion.Format) -> Titling.Subtitle.Style {
            `Story.Film Tests`.style
        }

        static func face() throws -> (directory: Swift.String, name: Swift.String) {
            let name = "story-command-tests.ttf"
            let directory = Swift.String(try File.Path.Temporary.directory)
            try Self.write(
                try ISO.`14496`.`22`.FontSubsetter(fontFile: `Story.Film Tests`.face).subset(characters: ["A", "b"]),
                Swift.String(try File.Path.Temporary.directory / "\(name)")
            )
            return (directory, name)
        }

        @Test
        func `a command draws the film with its face, and is refused without one`() throws {
            let film = `Story.Film Tests`.Tale()
            let face = try Self.face()
            let cut = try film.command(
                Film::Film.Command.Request(settings: ["fonts=\(face.directory)"]),
                over: .black,
                face: face.name,
                subtitles: Self.style
            )
            #expect(cut.parts.layers.map(\.content.key) == ["one", "two"])
            #expect(cut.sound == nil && cut.measures == nil)
            #expect(throws: Story.Command.Error.self) {
                try film.command(Film::Film.Command.Request(), over: .black, face: "none.ttf", subtitles: Self.style)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a command's sound fails on a take it cannot read`() async throws {
            let film = `Story.Film Tests`.Tale()
            let face = try Self.face()
            let kept = try Self.temporary("sound.json")
            try Self.write(Self.heard.json, kept)
            let sounding = film.sound({ _, rate, _ throws(Signal<Float>.Error) in try Self.played(0, rate) })
            let take = try Self.temporary("take.wav")
            let track = try Self.temporary("track.wav")
            for settings in [
                ["fonts=\(face.directory)", "heard=\(kept)", "voice=\(take)", "tracks=\(track)"],
                ["fonts=\(face.directory)"],
            ] {
                let cut = try film.command(
                    Film::Film.Command.Request(settings: settings),
                    over: .black,
                    face: face.name,
                    subtitles: Self.style,
                    sound: sounding
                )
                guard let sound = cut.sound, let ducked = cut.ducked, let measures = cut.measures else {
                    Issue.record("the command gave no sound")
                    return
                }
                await #expect(throws: Film::Film.Failure.self) { try await sound(false) }
                await #expect(throws: Film::Film.Failure.self) { try await ducked(false) }
                let mix = try Self.signal(0, seconds: 1)
                await #expect(throws: Film::Film.Failure.self) { try await measures(mix) }
            }
        }

        @Test(arguments: [Story.Command.Caching.cached, .uncached])
        func `a played score is told whether the run keeps what it plays`(_ caching: Story.Command.Caching) async throws {
            let film = `Story.Film Tests`.Tale()
            let schedule = film.schedule(heard: nil)
            // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await.
            let asked = Mutex<[Story.Command.Caching]>([])
            let sounding = film.sound({ schedule, rate, given throws(Signal<Float>.Error) in
                asked.withLock { $0.append(given) }
                return try Self.played(schedule.length, rate)
            })
            let voice = try Self.signal(0.2, seconds: Story.seconds(schedule.length))
            _ = try await sounding.mix(Story.Command.Told(schedule: schedule, read: nil, voice: voice, tracks: [], caching: caching))
            #expect(asked.withLock { $0 } == [caching])
        }

        @Test(arguments: [Story.Command.Caching.cached, .uncached])
        func `a score played to the read is told whether the run keeps what it plays`(_ caching: Story.Command.Caching) async throws {
            let film = `Story.Film Tests`.Read()
            let read = try #require(try film.recorded(Self.heard))
            let schedule = try film.laid(Self.heard)
            // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await.
            let asked = Mutex<[Story.Command.Caching]>([])
            let sounding = film.sound(read: { read, rate, given throws(Signal<Float>.Error) in
                asked.withLock { $0.append(given) }
                return try Self.played(read.length, rate)
            })
            let voice = try Self.signal(0.2, seconds: 2)
            _ = try await sounding.mix(Story.Command.Told(schedule: schedule, read: read, voice: voice, tracks: [], caching: caching))
            #expect(asked.withLock { $0 } == [caching])
        }

        @Test(.timeLimit(.minutes(1)), arguments: [false, true])
        func `a command tells its sound closures whether the run keeps what it plays`(_ uncached: Bool) async throws {
            struct Enough: Swift.Error {}
            let film = `Story.Film Tests`.Tale()
            let face = try Self.face()
            let take = try Self.temporary("told-\(uncached).wav")
            try Self.signal(0.2, seconds: 1).write(to: try Path(validating: take))
            // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await.
            let asked = Mutex<[Story.Command.Caching]>([])
            let sounding = film.sound({ _, _, given throws(Enough) in
                asked.withLock { $0.append(given) }
                throw Enough()
            })
            let cut = try film.command(
                Film::Film.Command.Request(settings: ["fonts=\(face.directory)", "voice=\(take)"], uncached: uncached),
                over: .black,
                face: face.name,
                subtitles: Self.style,
                sound: sounding
            )
            guard let sound = cut.sound, let ducked = cut.ducked, let measures = cut.measures else {
                Issue.record("the command gave no sound")
                return
            }
            await #expect(throws: Film::Film.Failure.self) { try await sound(!uncached) }
            await #expect(throws: Film::Film.Failure.self) { try await ducked(!uncached) }
            let mix = try Self.signal(0, seconds: 1)
            await #expect(throws: Film::Film.Failure.self) { try await measures(mix) }
            let given: Story.Command.Caching = uncached ? .uncached : .cached
            #expect(asked.withLock { $0 } == [given, given, given])
        }

        static func played(_ length: Rational, _ rate: Rate) throws(Signal<Float>.Error) -> (music: Signal<Float>, effects: Signal<Float>) {
            let count = rate.nearest(to: length).clamped(UInt.self)
            let quiet = try Signal<Float>(rate: rate, channels: 2, count: Cardinal(count), repeating: 0)
            return (quiet, quiet)
        }

        @Test
        func `a played score is mixed, ducked and set apart under the voice, scored once`() async throws {
            let film = `Story.Film Tests`.Tale()
            let schedule = film.schedule(heard: nil)
            let sounding = film.sound({ schedule, rate, _ throws(Signal<Float>.Error) in try Self.played(schedule.length, rate) })
            let told = Story.Command.Told(schedule: schedule, read: nil, voice: try Self.signal(0.2, seconds: Story.seconds(schedule.length)), tracks: [], caching: .cached)
            let mix = try await sounding.mix(told)
            #expect(mix.count == (try Self.played(schedule.length, told.voice.rate)).music.count)
            #expect(try await sounding.ducked(told).ducked.count == mix.count)
            #expect(try await sounding.apart(told).voice.count == mix.count)
            #expect(try await sounding.effects?(told).effects.count == mix.count)
        }

        @Test
        func `a score that fails to play is an error of sound`() async throws {
            struct Broken: Swift.Error {}
            let film = `Story.Film Tests`.Tale()
            let sounding = film.sound({ _, _, _ throws(Broken) in throw Broken() })
            let voice = try Self.signal(0.2, seconds: 1)
            let told = Story.Command.Told(schedule: film.schedule(heard: nil), read: nil, voice: voice, tracks: [], caching: .cached)
            await #expect {
                try await sounding.mix(told)
            } throws: { error in
                guard case .sound(let reason) = error as? Story.Command.Error else { return false }
                return reason is Broken
            }
        }

        @Test
        func `a score asked for twice at once is awaited and played once, and again only for a run that keeps nothing`() async throws {
            let film = `Story.Film Tests`.Tale()
            let schedule = film.schedule(heard: nil)
            // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await.
            let asked = Mutex<[Story.Command.Caching]>([])
            let sounding = film.sound({ schedule, rate, given async throws(Signal<Float>.Error) in
                asked.withLock { $0.append(given) }
                let length = await Task { schedule.length }.value
                return try Self.played(length, rate)
            })
            let voice = try Self.signal(0.2, seconds: Story.seconds(schedule.length))
            func told(_ caching: Story.Command.Caching) -> Story.Command.Told<`Story.Film Tests`.Tale.Theme> {
                Story.Command.Told(schedule: schedule, read: nil, voice: voice, tracks: [], caching: caching)
            }
            let kept = told(.cached)
            async let mix = sounding.mix(kept)
            async let ducked = sounding.ducked(kept)
            #expect(try await mix.count == ducked.ducked.count)
            #expect(asked.withLock { $0 } == [.cached])
            _ = try await sounding.apart(told(.uncached))
            #expect(asked.withLock { $0 } == [.cached, .uncached])
        }

        @Test
        func `a score played to the read needs one, and is mixed under the voice as read`() async throws {
            let film = `Story.Film Tests`.Read()
            let heard = Self.heard
            let read = try #require(try film.recorded(heard))
            let schedule = try film.laid(heard)
            let sounding = film.sound(read: { read, rate, _ throws(Signal<Float>.Error) in try Self.played(read.length, rate) })
            let voice = try Self.signal(0.2, seconds: 2)
            let told = Story.Command.Told(schedule: schedule, read: read, voice: voice, tracks: [], caching: .cached)
            let mix = try await sounding.mix(told)
            #expect(try await sounding.ducked(told).ducked.count == mix.count)
            #expect(try await sounding.apart(told).under.count == mix.count)
            #expect(try await sounding.effects?(told).voice.count == mix.count)
            let unread = Story.Command.Told(schedule: schedule, read: nil, voice: voice, tracks: [], caching: .cached)
            await #expect(throws: Story.Command.Error.self) { try await sounding.mix(unread) }
        }

        static func told(_ film: `Story.Film Tests`.Tale, _ name: Swift.String) throws -> Swift.String {
            let take = try Self.temporary(name)
            try Self.signal(0.2, seconds: 3).write(to: try Path(validating: take))
            return take
        }

        @Test
        func `a command mixes its take, and measures the voice, the effects and the words the mix loses`() async throws {
            struct Deaf: Swift.Error {}
            let film = `Story.Film Tests`.Tale()
            let face = try Self.face()
            let request = Film::Film.Command.Request(settings: ["fonts=\(face.directory)", "voice=\(try Self.told(film, "measured.wav"))"])
            let sounding = film.sound({ schedule, rate, _ throws(Signal<Float>.Error) in try Self.played(schedule.length, rate) })
            let bare = Story.Command.Sounding<`Story.Film Tests`.Tale.Theme>(mix: sounding.mix, ducked: sounding.ducked, apart: sounding.apart)
            #expect(bare.effects == nil)
            func cut(_ sound: `Story.Film Tests`.Tale.Sounding, _ hearing: Story.Command.Hearing?) throws -> Film::Film.Cut<Swift.String> {
                try film.command(request, over: .black, face: face.name, subtitles: Self.style, sound: sound, hearing: hearing)
            }
            let whole = try cut(sounding, Story.Command.Hearing { _, _ in Transcript(`Story.Film Tests`.paragraph) })
            guard let sound = whole.sound, let ducked = whole.ducked, let measures = whole.measures else {
                Issue.record("the command gave no sound")
                return
            }
            let mix = try await sound(true)
            #expect(!mix.isEmpty)
            #expect(try await ducked(true).ducked.count == mix.count)
            let level = "voice over music\tnothing under the voice"
            #expect(try await measures(mix) == [level, "effects\t0 begin", "lost\t0 of the 2 words heard in the voice alone, of 6 in the script"])
            let unheard = try cut(bare, nil).measures
            #expect(try await unheard?(mix) == [level])
            let slow = Story.Command.Sounding<`Story.Film Tests`.Tale.Theme>(
                mix: sounding.mix,
                ducked: sounding.ducked,
                apart: { told throws(any Swift.Error) in (told.voice, try Signal<Float>(rate: try Rate(1), channels: 1, count: 1, repeating: 0)) }
            )
            let unmeasured = try cut(slow, nil).measures
            await #expect(throws: Film::Film.Failure.self) { try await unmeasured?(mix) }
            let deaf = try cut(bare, Story.Command.Hearing { _, _ throws(Deaf) in throw Deaf() }).measures
            #expect(try await deaf?(mix) == [level, "lost\tnot heard: Deaf()"])
        }

        @Test
        func `a setting that is no path is refused`() throws {
            #expect { try `Story.Film Tests`.Tale().command(Film::Film.Command.Request(settings: ["heard=a\0b"]), over: .black, face: "", subtitles: Self.style) } throws: { error in
                if case .path = error as? Story.Command.Error { true } else { false }
            }
        }

        @Test
        func `what a take is heard to say is written where it was asked, or the command says why not`() async throws {
            let film = `Story.Film Tests`.Tale()
            let take = try Self.told(film, "dictated.wav")
            let written = try Self.temporary("dictated-\(UInt64.random(in: 0 ... .max)).json")
            let hearing = Story.Command.Hearing { _, _ in Transcript(`Story.Film Tests`.paragraph) }
            let said = try await film.heard(Film::Film.Command.Request(settings: ["heard=\(written)", "voice=\(take)"]), by: hearing)
            #expect(said == "heard 2 words of \(take) into \(written)")
            #expect(try Story.Command.heard(try Path(validating: written))?.transcript == (try Transcript.Heard(json: Self.heard.json)).transcript)
            let nowhere = Swift.String(try File.Path.Temporary.directory / "no such folder" / "heard.json")
            await #expect {
                try await film.heard(Film::Film.Command.Request(settings: ["heard=\(nowhere)", "voice=\(take)"]), by: hearing)
            } throws: { error in
                if case .write = error as? Story.Command.Error { true } else { false }
            }
        }

        @Test
        func `a film told as it is read is mixed with the voice where the read lays it, and a voice that does not fit is refused`() async throws {
            struct Broken: Swift.Error {}
            let film = `Story.Film Tests`.Read()
            let read = try #require(try film.recorded(Self.heard))
            let schedule = try film.laid(Self.heard)
            func told(_ voice: Signal<Float>) -> Story.Command.Told<Int> {
                Story.Command.Told(schedule: schedule, read: read, voice: voice, tracks: [], caching: .cached)
            }
            func sounds(_ error: any Swift.Error) -> Bool { if case .sound = error as? Story.Command.Error { true } else { false } }
            let played = film.sound({ schedule, rate, _ throws(Signal<Float>.Error) in try Self.played(schedule.length, rate) })
            let voice = try Self.signal(0.2, seconds: 2)
            let said = try await played.apart(told(voice)).voice
            let laid = try read.spoken(voice, length: read.length)
            #expect(said.count == laid.count && said.duration == read.length)
            let wide = try Signal<Float>(rate: voice.rate, channels: 3, count: voice.count, repeating: 0.1)
            await #expect { try await played.mix(told(wide)) } throws: { sounds($0) }
            let score = film.sound(read: { read, rate, _ throws(Signal<Float>.Error) in try Self.played(read.length, rate) })
            await #expect { try await score.mix(told(wide)) } throws: { sounds($0) }
            let broken = film.sound(read: { _, _, _ throws(Broken) in throw Broken() })
            await #expect { try await broken.mix(told(voice)) } throws: { sounds($0) }
        }

        @Test
        func `a run that is cancelled while another plays the score is told so`() async throws {
            let film = `Story.Film Tests`.Tale()
            let schedule = film.schedule(heard: nil)
            let (begun, begin) = AsyncStream<Void>.makeStream()
            let (ended, end) = AsyncStream<Void>.makeStream()
            let sounding = film.sound({ schedule, rate, _ async throws(Signal<Float>.Error) in
                begin.finish()
                for await _ in ended {}
                return try Self.played(schedule.length, rate)
            })
            let told = Story.Command.Told(schedule: schedule, read: nil, voice: try Self.signal(0.2, seconds: 1), tracks: [], caching: .cached)
            let playing = Task { try await sounding.mix(told) }
            for await _ in begun {}
            let waiting = Task { try await sounding.mix(told) }
            waiting.cancel()
            await #expect { try await waiting.value } throws: { error in
                if case .sound(let reason) = error as? Story.Command.Error { reason is CancellationError } else { false }
            }
            end.finish()
            _ = try await playing.value
        }

        @Test
        func `an act asked for is its beats, and one the film does not have stays as it was written`() {
            let film = `Story.Film Tests`.Tale()
            #expect(film.parts(of: ["still", "--act", "act", "3"]) == ["still", "--part", "one,two", "3"])
            for arguments in [["still"], ["--act"], ["--act", "none"]] { #expect(film.parts(of: arguments) == arguments) }
        }
    }
#endif
