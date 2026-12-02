#if Command
    public import Film
    public import Film_Command
    public import ISO_14496_22
    import Path
    public import Picture
    import RFC_5646
    public import Rate
    public import Signal
    import Sound
    import Sound_Decoding
    public import Story
    import Story_Sound
    public import Titling
    public import Transcript
    public import Transcript_Heard
    import Typesetting
    import Typesetting_File

    extension Story.Film {
        /// The film a request asks for, drawn over `ground`: its face, `face` in the folder `--set fonts=<dir>`
        /// names (`Fonts` where not given), bound as its places' typeface and given to `subtitles` with the film's
        /// format for the style its lines are set in; the read as heard from `--set heard=`; the language it is
        /// said in from `--set language=`, its first where not given; and for `mix` the recorded voice from
        /// `--set voice=` and its music's files from `--set tracks=`.
        public func command(
            _ request: Film::Film.Command.Request,
            over ground: Picture.Color,
            face: Swift.String,
            subtitles: @Sendable (ISO.`14496`.`22`.FontFile, Motion.Format) -> Titling.Subtitle.Style,
            sound: Sounding? = nil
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
            @Sendable func told() throws -> Story.Command.Told<Theme> {
                guard let voice else { throw Story.Command.Error.setting("voice") }
                #if canImport(AVFoundation)
                    let take = try Signal<Float>(decoding: voice, rate: try Rate(48000))
                    return Story.Command.Told(schedule: schedule, read: read, voice: take, tracks: tracks)
                #else
                    throw Story.Command.Error.decoding(voice)
                #endif
            }
            film.sound = { try sound.mix(try told()) }
            film.ducked = { try sound.ducked(try told()) }
            return film
        }

        /// The film's command line, `Film.Command.main` of the film drawn over `ground`, its face and the style of
        /// its lines as `command(_:over:face:subtitles:sound:)` takes them. `--act <name>` asks for the beats of an
        /// act, as `--part` asks for them by name.
        public func main(
            over ground: Picture.Color,
            face: Swift.String,
            subtitles: @escaping @Sendable (ISO.`14496`.`22`.FontFile, Motion.Format) -> Titling.Subtitle.Style,
            sound: Sounding? = nil
        ) async -> Never {
            var arguments = Array(CommandLine.arguments.dropFirst())
            if let flag = arguments.firstIndex(of: "--act"), flag + 1 < arguments.count,
                let beats = screenplay.beats(ofAct: arguments[flag + 1])
            {
                arguments[flag] = "--part"
                arguments[flag + 1] = screenplay.beats[beats].map(\.name).joined(separator: ",")
            }
            await Film::Film.Command.main(arguments: arguments) { request throws(Story.Command.Error) in
                try command(request, over: ground, face: face, subtitles: subtitles, sound: sound)
            }
        }
    }

    extension Story.Film {
        public func voice(_ heard: Transcript?, words: Story.Words? = nil) -> Story.Voice<Swift.String> {
            let lines = (words ?? self.words).script(keys)
            guard let heard else { return Story.Voice(estimating: lines) }
            return Story.Voice(lines, heard: heard)
        }

        /// The film laid on its tempo as `heard`, saying `words` where given, else its own.
        public func schedule(heard: Transcript?, words: Story.Words? = nil) -> Story.Schedule<Story.Scene, Theme> {
            Story.Schedule(screenplay, words: words ?? self.words, voice: voice(heard, words: words))
        }

        /// The read `heard` laid on this film, marked by `words` (its first language's where not given), or `nil`
        /// for a film laid on its tempo.
        public func recorded(_ heard: Transcript.Heard, words: Story.Words? = nil) throws(Story.Command.Error) -> Story.Read? {
            do throws(Story.Read.Error) {
                return try read(heard.written, words: words)
            } catch {
                throw .timing(error)
            }
        }

        /// The film laid from what was heard: as its read was recorded, where it follows its read, else on its
        /// tempo as the read was heard (paced at a fixed rate without one), saying `words` where given.
        public func laid(_ heard: Transcript.Heard?, words: Story.Words? = nil) throws(Story.Command.Error) -> Story.Schedule<Story.Scene, Theme> {
            guard case .read = timing else { return schedule(heard: heard?.transcript, words: words) }
            guard let heard, let read = try recorded(heard, words: words) else { throw .heard }
            do throws(Story.Read.Error) {
                return try Story.Schedule(screenplay, read: read)
            } catch {
                throw .timing(error)
            }
        }

        /// The film's words in the language tagged `tag`, or in its first language where no tag is given.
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
        /// How a film's sound is made: `Story.Command.Sounding` of its theme.
        public typealias Sounding = Story.Command.Sounding<Theme>

        /// A score played for a film: its music and its effects.
        public typealias Played = (music: Signal<Float>, effects: Signal<Float>)

        /// The sound of a film whose music is played to its schedule.
        public func sound(_ played: @escaping @Sendable (Story.Schedule<Story.Scene, Theme>, Rate) throws -> Played) -> Sounding {
            @Sendable func said(_ told: Story.Command.Told<Theme>) throws -> Signal<Float> {
                guard let read = told.read else { return try told.schedule.spoken(told.voice) }
                return try read.spoken(told.voice, length: read.length)
            }
            return Sounding(
                mix: { told in
                    let score = try played(told.schedule, told.voice.rate)
                    return try told.schedule.mix(music: score.music, effects: score.effects, said: try said(told))
                },
                ducked: { told in
                    try told.schedule.ducking(music: try played(told.schedule, told.voice.rate).music, said: try said(told))
                }
            )
        }

        /// The sound of a film that follows its read, its music played to the read's own words.
        public func sound(read played: @escaping @Sendable (Story.Read, Rate) throws -> Played) -> Sounding {
            Sounding(
                mix: { told in
                    guard let read = told.read else { throw Story.Command.Error.tempo }
                    let score = try played(read, told.voice.rate)
                    return try told.schedule.mix(music: score.music, effects: score.effects, said: try read.spoken(told.voice, length: read.length))
                },
                ducked: { told in
                    guard let read = told.read else { throw Story.Command.Error.tempo }
                    let music = try played(read, told.voice.rate).music
                    return try told.schedule.ducking(music: music, said: try read.spoken(told.voice, length: read.length))
                }
            )
        }

        #if canImport(AVFoundation)
            /// The sound of a film whose music is cut from recorded tracks, `--set tracks=<file>,...`, one for each of
            /// `themes` in order, laid by `motifs`.
            public func sound(tracks themes: [Theme], motifs: [Theme: Story.Motif]) -> Sounding {
                @Sendable func laid(_ told: Story.Command.Told<Theme>) throws -> [Theme: Signal<Float>] {
                    guard told.tracks.count == themes.count else { throw Story.Command.Error.setting("tracks") }
                    var laid: [Theme: Signal<Float>] = [:]
                    for (theme, track) in zip(themes, told.tracks) {
                        laid[theme] = try Signal<Float>(decoding: track, rate: told.voice.rate)
                    }
                    return laid
                }
                return Sounding(
                    mix: { told in try told.schedule.mix(try laid(told), motifs: motifs, voice: told.voice) },
                    ducked: { told in try told.schedule.ducking(try laid(told), motifs: motifs, voice: told.voice) }
                )
            }
        #endif
    }
#endif
