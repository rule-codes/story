public import Dependencies
import Dependency
public import ISO_14496_22

extension __DependencyValues {

    /// The stage of the frame being drawn: its clock, the length of its passage and its lines.
    public var stage: Story.Stage {
        get { self[Story.Stage.Key.self] }
        set { self[Story.Stage.Key.self] = newValue }
    }

    /// The format the frame is drawn in.
    public var format: Motion.Format {
        get { self[Motion.Format.Key.self] }
        set { self[Motion.Format.Key.self] = newValue }
    }

    /// The moment the frame draws: the instants of its turns and its framings.
    public var moment: Story.Moment {
        get { self[Story.Moment.Key.self] }
        set { self[Story.Moment.Key.self] = newValue }
    }

    /// How passages come onto the frame and leave it.
    public var transition: Story.Transition {
        get { self[Story.Transition.Key.self] }
        set { self[Story.Transition.Key.self] = newValue }
    }

    /// Where the frame's painting gathers as its passage comes and leaves.
    public var gather: Story.Transition.Gather.Points {
        get { self[Story.Transition.Gather.Points.Key.self] }
        set { self[Story.Transition.Gather.Points.Key.self] = newValue }
    }

    /// What is written on the frame's painting, under whatever is laid over the picture.
    public var lettering: [Picture.Element] {
        get { self[Story.Transition.Gather.Lettering.self] }
        set { self[Story.Transition.Gather.Lettering.self] = newValue }
    }

    /// The camera the frame is seen through.
    public var camera: Story.Camera {
        get { self[Story.Camera.Key.self] }
        set { self[Story.Camera.Key.self] = newValue }
    }

    /// The typeface the film's words are set in, or `nil` where none is bound.
    public var font: ISO.`14496`.`22`.FontFile? {
        get { self[Story.Font.Key.self] }
        set { self[Story.Font.Key.self] = newValue }
    }
}
