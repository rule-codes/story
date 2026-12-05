#if TranscriptDictation && canImport(Speech) && canImport(AVFAudio)
    public import Story
    public import Story_Command
    import Transcript
    import Transcript_Dictation_Speech

    extension Story.Command.Hearing {
        /// The device's dictation: a sound heard as `Transcript(dictating:in:expecting:)` hears it, with nothing
        /// expected, so that what it hears is not led by the script.
        public static var dictation: Self {
            Self { sound, language in try await Transcript(dictating: sound, in: language) }
        }
    }
#endif
