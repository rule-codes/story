public import Picture_Test_Support
public import Story

#if Watercolor
    public import Story_Watercolor
#endif

extension Story {
    public enum Laws {}
}

extension Story.Laws {
    public static func redraws(
        _ place: some Story.Place,
        at moment: Story.Moment,
        on format: Motion.Format
    ) throws(Typesetting.Error) -> Bool {
        try place.picture(moment, on: format) == place.picture(moment, on: format)
    }

    public static func says(_ film: some Story.Film) -> Bool {
        film.languages.allSatisfy { words in film.keys.allSatisfy { words.text[$0] != nil } }
    }

    public static func names(_ script: some Story.Script) -> Bool {
        let names = script.acts.map(\.name)
        return Set(names).count == names.count
    }
}

#if Watercolor
    extension Story.Laws {
        public static func repaints(
            _ place: some Story.Painting.Place,
            at moment: Story.Moment,
            on format: Motion.Format
        ) throws(Typesetting.Error) -> Bool {
            try redraws(place, at: moment, on: format)
        }
    }
#endif
