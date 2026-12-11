#if TranscriptDictation && canImport(Speech) && canImport(AVFAudio)
    public import Story
    public import Story_Command
    import Transcript
    import Transcript_Dictation_Speech

    extension Story.Command.Hearing {
        public static var dictation: Self {
            Self { sound, language in try await Transcript(dictating: sound, in: language) }
        }
    }
#endif
