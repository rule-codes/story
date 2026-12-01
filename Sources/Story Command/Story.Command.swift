#if Command
    import File_System
    public import Story
    public import Path
    public import Transcript
    public import Transcript_Heard

    extension Story {
        /// A told film's command line: `Film.Command` of a film laid on its tempo or on its read.
        public enum Command {}
    }

    extension Story.Command {
        static func path(_ text: Swift.String) throws(Error) -> Path {
            do throws(Path.Error) {
                return try Path(validating: text)
            } catch {
                throw .path(error)
            }
        }

        static func bytes(_ path: Path) throws(Error) -> [Byte] {
            do throws(File.System.Read.Full.Error) {
                return try File(path).read.bytes()
            } catch {
                throw .read(error)
            }
        }

        /// What the file at `path` heard, or nil where there is none.
        public static func heard(_ path: Path) throws(Error) -> Transcript.Heard? {
            guard File(path).stat.exists else { return nil }
            let bytes = try bytes(path)
            do throws(Transcript.Heard.Error) {
                return try Transcript.Heard(json: bytes)
            } catch {
                throw .transcript(error)
            }
        }
    }
#endif
