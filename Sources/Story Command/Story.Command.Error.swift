#if Command
    public import File_System
    public import Story
    public import Path
    public import Transcript
    public import Transcript_Heard
    public import Typesetting
    public import Typesetting_File

    extension Story.Command {
        /// Why a told film could not be made from a request.
        public enum Error: Swift.Error {
            case path(Path.Error)
            case read(File.System.Read.Full.Error)
            case face(Typesetting.File.Error)
            case transcript(Transcript.Heard.Error)
            /// The film follows its read, and no heard file was given, or it holds no words.
            case heard
            /// A language the film is not said in, with the tags of those it is.
            case language(Swift.String, spoken: [Swift.String])
            case timing(Story.Read.Error)
            /// A setting the film's sound needs and was not given.
            case setting(Swift.String)
            /// The film is laid on its tempo, and its sound follows a read.
            case tempo
            /// A sound file this platform cannot decode: decoding needs AVFoundation.
            case decoding(Path)
            /// A recorded voice could not be heard, with the reason.
            case hearing(any Swift.Error)
            /// A heard file could not be written.
            case write(File.System.Write.Atomic.Error)
        }
    }
#endif
