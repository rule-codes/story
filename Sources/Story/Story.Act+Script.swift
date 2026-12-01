extension Story.Act: Story.Script where Scene == Story.Scene {
    public var acts: [Story.Act<Story.Scene, Theme>] { [self] }
}
