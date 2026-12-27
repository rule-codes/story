#if Command
    import Cache
    import File_System
    public import Film
    public import Film_Command
    public import ISO_14496_22
    import Path
    public import Picture
    import IETF_RFC_5646
    public import Rate
    public import Signal
    import Sound
    import Sound_AVFoundation
    public import Story
    import Story_Sound
    public import Titling
    public import Transcript
    public import Transcript_Heard
    import Typesetting
    import Typesetting_File

    extension Story.Film {
        public func command(
            _ request: Film::Film.Command.Request,
            over ground: Picture.Color,
            face: Swift.String,
            subtitles: @Sendable (ISO.`14496`.`22`.FontFile, Motion.Format) -> Titling.Subtitle.Style,
            sound: Sounding? = nil,
            hearing: Story.Command.Hearing? = nil
        ) throws(Story.Command.Error) -> Film::Film.Cut<Swift.String> {
            let words = try self.words(language: request.value("language"))
            let heard = try request.value("heard").flatMap { text throws(Story.Command.Error) in
                try Story.Command.heard(try Story.Command.path(text))
            }
            let schedule = try laid(heard, words: words)
            let font: ISO.`14496`.`22`.FontFile
            do throws(Typesetting.File.Error) {
                font = try ISO.`14496`.`22`.FontFile(reading: (request.value("fonts") ?? "Fonts") + "/" + face)
            } catch {
                throw .face(error)
            }
            var film = cut(schedule, over: ground, face: font, subtitles: subtitles(font, format))
            guard let sound else { return film }
            let voice = try request.value("voice").map { text throws(Story.Command.Error) in try Story.Command.path(text) }
            let tracks = try (request.value("tracks") ?? "").split(separator: ",").map { text throws(Story.Command.Error) in
                try Story.Command.path(Swift.String(text))
            }
            let read = try heard.flatMap { heard throws(Story.Command.Error) in try recorded(heard, words: words) }
            @Sendable func take(_ voice: Path) throws(Story.Command.Error) -> Signal<Float> {
                #if canImport(AVFoundation)
                    do {
                        return try Signal<Float>(decoding: voice, rate: try Rate(48000))
                    } catch {
                        throw .sound(error)
                    }
                #else
                    throw .decoding(voice)
                #endif
            }
            @Sendable func told(_ caching: Story.Command.Caching) throws(Story.Command.Error) -> Story.Command.Told<Theme> {
                guard let voice else { throw .setting("voice") }
                return Story.Command.Told(schedule: schedule, read: read, voice: try take(voice), tracks: tracks, caching: caching)
            }
            film.sound = { cached async throws(Film::Film.Failure) in
                do throws(Story.Command.Error) {
                    return try await sound.mix(try told(Story.Command.Caching(cached: cached)))
                } catch {
                    throw Film::Film.Failure(error.reason)
                }
            }
            film.ducked = { cached async throws(Film::Film.Failure) in
                do throws(Story.Command.Error) {
                    return try await sound.ducked(try told(Story.Command.Caching(cached: cached)))
                } catch {
                    throw Film::Film.Failure(error.reason)
                }
            }
            let script = Transcript.Script(words.script(keys).map { $0.lines.map { $0.joined(separator: " ") }.joined(separator: "\n") }.joined(separator: "\n\n"))
            let language = words.language
            let caching = Story.Command.Caching(cached: !request.uncached)
            film.measures = { mix async throws(Film::Film.Failure) in
                let apart: (voice: Signal<Float>, under: Signal<Float>)
                let effects: (voice: Signal<Float>, effects: Signal<Float>)?
                do throws(Story.Command.Error) {
                    apart = try await sound.apart(try told(caching))
                    effects = try await sound.effects?(try told(caching))
                } catch {
                    throw Film::Film.Failure(error.reason)
                }
                var lines: [Swift.String]
                do throws(Signal<Float>.Error) {
                    lines = try Story.Command.level(of: apart.voice, over: apart.under)
                    if let effects {
                        lines += try Story.Command.effects(effects.effects, under: effects.voice)
                    }
                } catch {
                    throw Film::Film.Failure(error)
                }
                if let hearing {
                    do throws(Story.Command.Error) {
                        let clear = try await hearing.heard(apart.voice, language)
                        lines += Story.Command.lost(script, clear: clear, mixed: try await hearing.heard(mix, language))
                    } catch {
                        lines.append("lost\tnot heard: \(error.reason)")
                    }
                }
                return lines
            }
            return film
        }

        public func main(
            over ground: Picture.Color,
            face: Swift.String,
            subtitles: @escaping @Sendable (ISO.`14496`.`22`.FontFile, Motion.Format) -> Titling.Subtitle.Style,
            sound: Sounding? = nil,
            hearing: Story.Command.Hearing? = nil
        ) async -> Never {
            var arguments = Array(CommandLine.arguments.dropFirst())
            if let flag = arguments.firstIndex(of: "--act"), flag + 1 < arguments.count,
                let beats = screenplay.beats(ofAct: arguments[flag + 1])
            {
                arguments[flag] = "--part"
                arguments[flag + 1] = screenplay.beats[beats].map(\.name).joined(separator: ",")
            }
            await Film::Film.Command.main(arguments: arguments) { request async throws(Story.Command.Error) in
                if let hearing { try await heard(request, by: hearing) }
                return try command(request, over: ground, face: face, subtitles: subtitles, sound: sound, hearing: hearing)
            }
        }

        public func heard(_ request: Film::Film.Command.Request, by hearing: Story.Command.Hearing) async throws(Story.Command.Error) {
            guard let file = request.value("heard"), let take = request.value("voice") else { return }
            let path = try Story.Command.path(file)
            guard !File(path).stat.exists else { return }
            let language = try words(language: request.value("language")).language
            let voice = try Story.Command.path(take)
            #if canImport(AVFoundation)
                let sound: Signal<Float>
                do {
                    sound = try Signal<Float>(decoding: voice, rate: try Rate(48000))
                } catch {
                    throw .hearing(error)
                }
                let transcript = try await hearing.heard(sound, language)
                do throws(File.System.Write.Atomic.Error) {
                    try File(path).write.atomic(Transcript.Heard(transcript).json.span)
                } catch {
                    throw .write(error)
                }
                print("heard \(transcript.words.count) words of \(take) into \(file)")
            #else
                throw .decoding(voice)
            #endif
        }
    }

    extension Story.Film {
        public func voice(_ heard: Transcript?, words: Story.Words? = nil) -> Story.Voice<Swift.String> {
            let lines = (words ?? self.words).script(keys)
            guard let heard else { return Story.Voice(estimating: lines) }
            return Story.Voice(lines, heard: heard)
        }

        public func schedule(heard: Transcript?, words: Story.Words? = nil) -> Story.Schedule<Story.Scene, Theme> {
            Story.Schedule(screenplay, words: words ?? self.words, voice: voice(heard, words: words))
        }

        public func recorded(_ heard: Transcript.Heard, words: Story.Words? = nil) throws(Story.Command.Error) -> Story.Read? {
            do throws(Story.Read.Error) {
                return try read(heard.written, words: words)
            } catch {
                throw .timing(error)
            }
        }

        public func laid(_ heard: Transcript.Heard?, words: Story.Words? = nil) throws(Story.Command.Error) -> Story.Schedule<Story.Scene, Theme> {
            guard case .read = timing else { return schedule(heard: heard?.transcript, words: words) }
            guard let heard, let read = try recorded(heard, words: words) else { throw .heard }
            do throws(Story.Read.Error) {
                return try Story.Schedule(screenplay, read: read)
            } catch {
                throw .timing(error)
            }
        }

        public func words(language tag: Swift.String?) throws(Story.Command.Error) -> Story.Words {
            guard let tag else { return words }
            let tagged: IETF.RFC.`5646`.Tag?
            do throws(IETF.RFC.`5646`.Error) {
                tagged = try IETF.RFC.`5646`.Tag(tag)
            } catch {
                tagged = nil
            }
            guard let language = tagged, let words = words(in: language) else {
                throw .language(tag, spoken: languages.map(\.language.value))
            }
            return words
        }
    }

    extension Story.Film {
        public typealias Sounding = Story.Command.Sounding<Theme>

        public typealias Played = (music: Signal<Float>, effects: Signal<Float>)

        public func sound<Failure: Swift.Error>(
            _ played: @escaping @Sendable (Story.Schedule<Story.Scene, Theme>, Rate, Story.Command.Caching) async throws(Failure) -> Played
        ) -> Sounding {
            @Sendable func said(_ told: Story.Command.Told<Theme>) throws(Story.Command.Error) -> Signal<Float> {
                do throws(Signal<Float>.Error) {
                    guard let read = told.read else { return try told.schedule.spoken(told.voice) }
                    return try read.spoken(told.voice, length: read.length)
                } catch {
                    throw .sound(error)
                }
            }
            let kept = Cache<Story.Command.Caching, Played>()
            @Sendable func score(_ told: Story.Command.Told<Theme>) async throws(Story.Command.Error) -> Played {
                do throws(Cache<Story.Command.Caching, Played>.Error) {
                    return try await kept.value(for: told.caching) { () async throws(Failure) -> Played in
                        try await played(told.schedule, told.voice.rate, told.caching)
                    }
                } catch {
                    throw .played(error)
                }
            }
            return Sounding(
                mix: { told in
                    let score = try await score(told)
                    return try told.schedule.mix(music: score.music, effects: score.effects, said: try said(told))
                },
                ducked: { told in
                    try told.schedule.ducking(music: try await score(told).music, said: try said(told))
                },
                apart: { told in
                    let score = try await score(told)
                    return try told.schedule.apart(music: score.music, effects: score.effects, said: try said(told))
                },
                effects: { told in
                    let score = try await score(told)
                    let alone = try told.schedule.apart(music: try Self.silence(like: score.music), effects: score.effects, said: try said(told))
                    return (alone.voice, alone.under)
                }
            )
        }

        public func sound<Failure: Swift.Error>(read played: @escaping @Sendable (Story.Read, Rate, Story.Command.Caching) async throws(Failure) -> Played) -> Sounding {
            let kept = Cache<Story.Command.Caching, Played>()
            @Sendable func score(_ told: Story.Command.Told<Theme>) async throws(Story.Command.Error) -> (played: Played, said: Signal<Float>) {
                guard let read = told.read else { throw .tempo }
                let score: Played
                do throws(Cache<Story.Command.Caching, Played>.Error) {
                    score = try await kept.value(for: told.caching) { () async throws(Failure) -> Played in
                        try await played(read, told.voice.rate, told.caching)
                    }
                } catch {
                    throw .played(error)
                }
                do throws(Signal<Float>.Error) {
                    return (score, try read.spoken(told.voice, length: read.length))
                } catch {
                    throw .sound(error)
                }
            }
            return Sounding(
                mix: { told in
                    let score = try await score(told)
                    return try told.schedule.mix(music: score.played.music, effects: score.played.effects, said: score.said)
                },
                ducked: { told in
                    let score = try await score(told)
                    return try told.schedule.ducking(music: score.played.music, said: score.said)
                },
                apart: { told in
                    let score = try await score(told)
                    return try told.schedule.apart(music: score.played.music, effects: score.played.effects, said: score.said)
                },
                effects: { told in
                    let score = try await score(told)
                    let alone = try told.schedule.apart(music: try Self.silence(like: score.played.music), effects: score.played.effects, said: score.said)
                    return (alone.voice, alone.under)
                }
            )
        }

        static func silence(like signal: Signal<Float>) throws(Signal<Float>.Error) -> Signal<Float> {
            try Signal<Float>(rate: signal.rate, channels: signal.channels, count: signal.count, repeating: 0)
        }

        #if canImport(AVFoundation)
            public func sound(tracks themes: [Theme], motifs: [Theme: Story.Motif]) -> Sounding {
                @Sendable func laid(_ told: Story.Command.Told<Theme>) throws(Story.Command.Error) -> [Theme: Signal<Float>] {
                    guard told.tracks.count == themes.count else { throw .setting("tracks") }
                    var laid: [Theme: Signal<Float>] = [:]
                    for (theme, track) in zip(themes, told.tracks) {
                        do {
                            laid[theme] = try Signal<Float>(decoding: track, rate: told.voice.rate)
                        } catch {
                            throw .sound(error)
                        }
                    }
                    return laid
                }
                return Sounding(
                    mix: { told in try told.schedule.mix(try laid(told), motifs: motifs, voice: told.voice) },
                    ducked: { told in try told.schedule.ducking(try laid(told), motifs: motifs, voice: told.voice) },
                    apart: { told in
                        (try told.schedule.spoken(told.voice), try told.schedule.ducking(try laid(told), motifs: motifs, voice: told.voice).ducked)
                    }
                )
            }
        #endif
    }
#endif
