#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_5646
    import ISO_14496_22
    import Ordinal
    import Picture
    import Rate
    import Rational
    import Story
    import Tempo
    import Testing
    import Titling
    import Transcript

    extension Allocations {
        private struct Road: Story.Place {
            enum Turn: Hashable, Sendable, CaseIterable {
                case walks
            }

            func making(over: [Picture.Element]) -> Picture.Making { Picture.Making { _ in Picture(over) } }
        }

        private struct Tale: Story.Film {
            typealias Theme = Int

            let tempo: Tempo
            let timing: Story.Timing

            var words: Story.Words { Story.Words(.nl, ["one": "{start} A b."]) }

            var body: some Story.Script<Int> {
                Story.Act<Story.Scene, Int>("act") {
                    Story.Beat<Story.Scene, Int>("one", in: Road()).at(.mark("start"))
                }
            }
        }

        private static let face = ISO.`14496`.`22`.FontFile(
            data: [],
            head: ISO.`14496`.`22`.HeadTable(unitsPerEm: 1000),
            hhea: ISO.`14496`.`22`.HheaTable(ascender: 800, descender: -200, lineGap: 100, advanceWidthMax: 500, numberOfHMetrics: 0),
            hmtx: ISO.`14496`.`22`.HmtxTable(hMetrics: [], leftSideBearings: [], numberOfHMetrics: 0),
            maxp: ISO.`14496`.`22`.MaxpTable(numGlyphs: 0),
            cmap: ISO.`14496`.`22`.CmapTable(version: 0, encodingRecords: [], unicodeMapping: [:]),
            name: ISO.`14496`.`22`.NameTable(format: 0, nameRecords: [], strings: [:]),
            post: ISO.`14496`.`22`.PostTable(
                version: ISO.`14496`.`22`.Fixed(integer: 3, fraction: 0),
                italicAngle: 0,
                underlinePosition: -100,
                underlineThickness: 50,
                isFixedPitch: false
            ),
            os2: nil,
            loca: ISO.`14496`.`22`.LocaTable(offsets: [0]),
            glyf: ISO.`14496`.`22`.GlyfTable(data: [], tableOffset: 0),
            kern: nil
        )

        private static var style: Titling.Subtitle.Style {
            Titling.Subtitle.Style(
                ink: Picture.Ink(font: face, size: 40, color: .black),
                measure: 1600,
                leading: 1.2,
                rows: 2,
                least: 0.5,
                opacity: 1,
                rise: 8,
                blur: (whole: 0, coming: 4),
                blend: .normal,
                ascent: 0.8,
                band: nil
            )
        }

        private static var paragraphs: [[Transcript.Word]] {
            [[Transcript.Word("A", over: 0.5..<0.8), Transcript.Word("b.", over: 0.9..<1.2)]]
        }

        // CEILING: Each result holds what the call makes of the film: its acts, its screenplay, its schedule
        // and its cut.
        @Test
        func `Story film calls on a told film`() throws {
            let film = Tale(tempo: try Tempo(minute: 60), timing: .tempo)
            let voice = Story.Voice<Swift.String>(estimating: film.words.script(film.keys))
            let schedule = film.schedule(voice)
            let style = Self.style
            let face = Self.face
            Self.record("Story.Film.format", expected: 0) { Benchmark.consume(film.format) }
            Self.record("Story.Film.subtitles(_:)", expected: 0) { Benchmark.consume(film.subtitles(style)) }
            Self.record("Story.Film.place(of:)", expected: 0) { Benchmark.consume(film.place(of: style)) }
            Self.record("Story.Film.translations", expected: 0) { Benchmark.consume(film.translations) }
            Self.record("Story.Film.languages", expected: 3) { Benchmark.consume(film.languages) }
            Self.record("Story.Film.words(in:)", expected: 3) { Benchmark.consume(film.words(in: .nl)) }
            Self.record("Story.Film.screenplay", expected: 12) { Benchmark.consume(film.screenplay) }
            Self.record("Story.Film.keys", expected: 18) { Benchmark.consume(film.keys) }
            Self.record("Story.Film.schedule(_:)", expected: 21) { Benchmark.consume(film.schedule(voice)) }
            Self.record("Story.Film.cut(_:over:face:subtitles:)", expected: 11) {
                Benchmark.consume(film.cut(schedule, over: .black, face: face, subtitles: style))
            }
        }

        // CEILING: The read holds its words and marks, and the schedule made from it holds the film's beats
        // and their lines.
        @Test
        func `Story film calls on a film told as it is read`() throws {
            let film = Tale(tempo: try Tempo(minute: 60), timing: .read(lead: 1, air: [0.5]))
            let paragraphs = Self.paragraphs
            Self.record("Story.Film.timing", expected: 0) { Benchmark.consume(film.timing) }
            Self.record("Story.Film.read(_:words:)", expected: 7) {
                Benchmark.consume(Result { () throws(Story.Read.Error) in try film.read(paragraphs) })
            }
            Self.record("Story.Film.schedule(read:words:)", expected: 27) {
                Benchmark.consume(Result { () throws(Story.Read.Error) in try film.schedule(read: paragraphs) })
            }
            let read = try #require(try film.read(paragraphs))
            let screenplay = film.screenplay
            Self.record("Story.Schedule.init(_:read:)", expected: 8) {
                Benchmark.consume(Result { () throws(Story.Read.Error) in try Story.Schedule(screenplay, read: read) })
            }
        }

        // CEILING: A picture, a making, a proof or a scene holds the place it draws, in closures and arrays
        // of its own.
        @Test
        func `Story places answer for themselves`() {
            let road = Road()
            let moment = Story.Moment.still
            let stage = Story.Stage.still
            Self.record("Story.Place.events(on:)", expected: 0) { Benchmark.consume(road.events(on: stage)) }
            Self.record("Story.Place.way", expected: 0) { Benchmark.consume(road.way) }
            Self.record("Story.Place.leaving", expected: 0) { Benchmark.consume(road.leaving) }
            Self.record("Story.Place.making(_:on:over:)", expected: 1) { Benchmark.consume(road.making(moment, on: .wide)) }
            Self.record("Story.Place.picture(_:on:over:)", expected: 7) {
                do { Benchmark.consume(try road.picture(moment, on: .wide)) } catch {}
            }
            Self.record("Story.Proof.init(_:on:_:turns:framing:)", expected: 1) {
                Benchmark.consume(Story.Proof("a", road, turns: []))
            }
            Self.record("Story.Proof.init(_:on:_:framing:)", expected: 6) { Benchmark.consume(Story.Proof("a", road)) }
            Self.record("Story.Scene.init(_:opening:lines:)", expected: 2) { Benchmark.consume(Story.Scene(road)) }
            Self.record("Story.Beat.init(_:in:opening:lines:)", expected: 2) {
                Benchmark.consume(Story.Beat<Story.Scene, Int>("a", in: road))
            }
        }

        // CEILING: Each result is the value asked for: the arrays of acts, beats and events, and the cut with
        // its drawings.
        @Test
        func `Story turns events and acts`() throws {
            let turn = Story.Turn(1)
            let other = Story.Turn(2)
            let event = Story.Event(1, at: 0)
            let beat = Story.Beat<Story.Scene, Int>("a", in: Road())
            let beats = [beat]
            let act = Story.Act<Story.Scene, Int>("a", beats: beats)
            let tempo = try Tempo(minute: 60)
            let schedule = Story.Schedule(
                Story.Screenplay<Story.Scene, Int>(tempo: tempo, beats: beats),
                starts: [0],
                lines: [[1..<2]],
                end: 4
            )
            let layers = schedule.beats
            Self.record("Story.Turn.==(_:_:)", expected: 0) { Benchmark.consume(turn == other) }
            Self.record("Story.Turn.hash(into:)", expected: 0) {
                var hasher = Hasher()
                turn.hash(into: &hasher)
                Benchmark.consume(hasher.finalize())
            }
            Self.record("Story.Event.names(_:)", expected: 0) { Benchmark.consume(event.names(1)) }
            Self.record("Story.Moment.Turn.init(_: Story.Turn, at: Rational)", expected: 0) {
                Benchmark.consume(Story.Moment.Turn(turn, at: 1))
            }
            Self.record("Story.Scene.Line.init(turn:framing:at:span:)", expected: 0) {
                Benchmark.consume(Story.Scene.Line(turn: turn, framing: nil))
            }
            Self.record("Story.Act.init(_:_:)", expected: 4) {
                Benchmark.consume(Story.Act<Story.Scene, Int>("a") { beat })
            }
            Self.record("Story.Act.acts", expected: 1) { Benchmark.consume(act.acts) }
            Self.record("Story.Acts.Builder.buildExpression(_: Story.Act<Story.Scene, Theme>)", expected: 1) {
                Benchmark.consume(Story.Acts<Int>.Builder.buildExpression(act))
            }
            Self.record("Story.Screenplay.init(tempo:_:)", expected: 4) {
                Benchmark.consume(Story.Screenplay<Story.Scene, Int>(tempo: tempo) { act })
            }
            Self.record("Story.Schedule.init(beats:tempo:)", expected: 0) {
                Benchmark.consume(Story.Schedule<Story.Scene, Int>(beats: layers, tempo: tempo))
            }
            Self.record("Story.Schedule.length", expected: 1) { Benchmark.consume(schedule.length) }
            Self.record("Story.Schedule.index(of:)", expected: 1) { Benchmark.consume(schedule.index(of: "a")) }
            Self.record("Story.Schedule.instant(read:)", expected: 2) { Benchmark.consume(schedule.instant(read: 1)) }
            Self.record("Story.Schedule.happened(_:in:)", expected: 3) { Benchmark.consume(schedule.happened(1, in: "a")) }
            let face = Self.face
            let style = Self.style
            Self.record("Story.Schedule.cut(_:over:face:subtitles:at:)", expected: 11) {
                Benchmark.consume(schedule.cut(.wide, over: .black, face: face, subtitles: style, at: Picture.Plane.Point<2>([960, 1000])))
            }
        }
    }
#endif
