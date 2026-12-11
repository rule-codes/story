public import Film
public import IETF_RFC_5646
public import ISO_14496_22
public import Picture
public import Titling
public import Transcript

extension Story {

    public protocol Film: Film::Film.`Protocol`, Sendable {
        associatedtype Theme: Hashable & Sendable
        associatedtype Body: Story.Script<Theme>

        var tempo: Tempo { get }

        var words: Story.Words { get }

        var translations: [Story.Words] { get }

        func subtitles(_ style: Titling.Subtitle.Style) -> (place: Picture.Plane.Point<2>, style: Titling.Subtitle.Style)

        var timing: Story.Timing { get }

        @Story.Acts<Theme>.Builder var body: Body { get }
    }
}

extension Story.Film {
    public var format: Motion.Format { .wide }

    public func subtitles(_ style: Titling.Subtitle.Style) -> (place: Picture.Plane.Point<2>, style: Titling.Subtitle.Style) {
        (place(of: style), style)
    }

    public func place(of style: Titling.Subtitle.Style) -> Picture.Plane.Point<2> {
        let size = format.size
        return Picture.Plane.Point<2>([size.width.underlying / 2, 0.95 * size.height.underlying - style.descent * style.ink.size])
    }

    public var timing: Story.Timing { .tempo }

    public var translations: [Story.Words] { [] }

    public var languages: [Story.Words] { [words] + translations }

    public func words(in language: IETF.RFC.`5646`.Tag) -> Story.Words? {
        languages.first { $0.language == language }
    }

    public var screenplay: Story.Screenplay<Story.Scene, Theme> {
        Story.Screenplay(tempo: tempo, acts: body.acts)
    }

    public var keys: [Swift.String] {
        var seen: Set<Swift.String> = []
        return screenplay.beats.map(\.words).filter { seen.insert($0).inserted }
    }

    public func schedule(_ voice: Story.Voice<Swift.String>) -> Story.Schedule<Story.Scene, Theme> {
        Story.Schedule(screenplay, words: words, voice: voice)
    }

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

    public func read(_ paragraphs: [[Transcript.Word]], words: Story.Words? = nil) throws(Story.Read.Error) -> Story.Read? {
        guard case .read(let lead, let air) = timing else { return nil }
        return try Story.Read(paragraphs, lead: lead, air: air, words: words ?? self.words)
    }

    public func schedule(read paragraphs: [[Transcript.Word]], words: Story.Words? = nil) throws(Story.Read.Error) -> Story.Schedule<Story.Scene, Theme>? {
        guard let read = try read(paragraphs, words: words) else { return nil }
        return try Story.Schedule(screenplay, read: read)
    }
}
