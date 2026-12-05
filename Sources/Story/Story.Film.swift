public import Film
public import ISO_14496_22
public import Picture
public import IETF_RFC_5646
public import Titling
public import Transcript

extension Story {

    /// A film told in places: a film at its format, whose `body` declares its acts of beats, with the tempo its
    /// clock keeps and its words. Film, act, beat and place each have one body.
    public protocol Film: Film::Film.`Protocol`, Sendable {
        associatedtype Theme: Hashable & Sendable
        associatedtype Body: Story.Script<Theme>

        /// The music's clock.
        var tempo: Tempo { get }

        /// Every word the film says, by key, in its first language.
        var words: Story.Words { get }

        /// Every word the film says in each of its other languages.
        var translations: [Story.Words] { get }

        /// Where the film's lines are set, the middle of their last baseline, and the style they are set in: the
        /// house's `style` as this film takes it.
        func subtitles(_ style: Titling.Subtitle.Style) -> (place: Picture.Plane.Point<2>, style: Titling.Subtitle.Style)

        /// How the film is laid in time: on its tempo, or as its read was recorded.
        var timing: Story.Timing { get }

        /// The film's acts, in order.
        @Story.Acts<Theme>.Builder var body: Body { get }
    }
}

extension Story.Film {
    public var format: Motion.Format { .wide }

    /// The house's style as it is, at `place(of:)`.
    public func subtitles(_ style: Titling.Subtitle.Style) -> (place: Picture.Plane.Point<2>, style: Titling.Subtitle.Style) {
        (place(of: style), style)
    }

    /// Where lines set in `style` stand unless the film says otherwise: across the middle of the frame, the
    /// lowest ink of their last row at 95 % of its height, clear of what a player or a phone lays over the
    /// bottom edge.
    public func place(of style: Titling.Subtitle.Style) -> Picture.Plane.Point<2> {
        let size = format.size
        return Picture.Plane.Point<2>([size.width.underlying / 2, 0.95 * size.height.underlying - style.descent * style.ink.size])
    }

    public var timing: Story.Timing { .tempo }

    public var translations: [Story.Words] { [] }

    /// The film's words in each of its languages, its first language first.
    public var languages: [Story.Words] { [words] + translations }

    /// The film's words in `language`, or `nil` where the film does not speak it.
    public func words(in language: IETF.RFC.`5646`.Tag) -> Story.Words? {
        languages.first { $0.language == language }
    }

    /// The film's script set on its tempo.
    public var screenplay: Story.Screenplay<Story.Scene, Theme> {
        Story.Screenplay(tempo: tempo, acts: body.acts)
    }

    /// The keys of the film's words in the order its beats say them, each once.
    public var keys: [Swift.String] {
        var seen: Set<Swift.String> = []
        return screenplay.beats.map(\.words).filter { seen.insert($0).inserted }
    }

    /// The film laid on its tempo with `voice`.
    public func schedule(_ voice: Story.Voice<Swift.String>) -> Story.Schedule<Story.Scene, Theme> {
        Story.Schedule(screenplay, words: words, voice: voice)
    }

    /// The film as `schedule` lays it, over `ground`: its places drawn with `face` bound as their typeface, and its
    /// lines set in the house's subtitle `style` as the film takes it.
    public func cut(
        _ schedule: Story.Schedule<Story.Scene, Theme>,
        over ground: Picture.Color,
        face: ISO.`14496`.`22`.FontFile,
        subtitles style: Titling.Subtitle.Style
    ) -> Film::Film.Cut<Swift.String> {
        let set = subtitles(style)
        return schedule.cut(format, over: ground, face: face, subtitles: set.style, at: set.place)
    }
}

extension Story.Film {

    /// The read of `paragraphs` as the film lays it, marked by `words` (its first language's where not given);
    /// `nil` for a film laid on its tempo.
    public func read(_ paragraphs: [[Transcript.Word]], words: Story.Words? = nil) throws(Story.Read.Error) -> Story.Read? {
        guard case .read(let lead, let air) = timing else { return nil }
        return try Story.Read(paragraphs, lead: lead, air: air, words: words ?? self.words)
    }

    /// The film laid as `paragraphs` of its read were recorded, marked by `words` (its first language's where not
    /// given), where its timing follows the read; `nil` for a film laid on its tempo.
    public func schedule(read paragraphs: [[Transcript.Word]], words: Story.Words? = nil) throws(Story.Read.Error) -> Story.Schedule<Story.Scene, Theme>? {
        guard let read = try read(paragraphs, words: words) else { return nil }
        return try Story.Schedule(screenplay, read: read)
    }
}
