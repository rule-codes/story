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
    import Synchronization
    import Testing
    import Titling
    import Transcript
    import Transcript_Heard

    @Suite
    struct `Story.Command Tests` {
        static func signal(_ amplitude: Float, seconds: Double) throws -> Signal<Float> {
            let count = Int(seconds * 48_000)
            return try Signal(rate: try Rate(48_000), channels: [(0..<count).map { $0 % 48 < 24 ? amplitude : -amplitude }])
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
        }

        @Test
        func `the voice over the music is said in decibels, or that nothing is under it`() throws {
            let voice = try Self.signal(0.5, seconds: 2)
            let under = try Self.signal(0.25, seconds: 2)
            #expect(try Story.Command.level(of: voice, over: under).first?.hasPrefix("voice over music\t6.0 dB typical") == true)
            #expect(try Story.Command.level(of: voice, over: try Self.signal(0, seconds: 2)) == ["voice over music\tnothing under the voice"])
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
            try await film.heard(Film::Film.Command.Request(), by: hearing)
            let take = try Self.temporary("take.wav")
            try await film.heard(Film::Film.Command.Request(settings: ["heard=\(kept)", "voice=\(take)"]), by: hearing)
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
            #if canImport(AVFoundation)
                let decodes = true
            #else
                let decodes = false
            #endif
            let given: Story.Command.Caching = uncached ? .uncached : .cached
            #expect(asked.withLock { $0 } == (decodes ? [given, given, given] : []))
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
    }
#endif
