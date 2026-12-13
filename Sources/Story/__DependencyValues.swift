public import Dependency
public import ISO_14496_22

extension __Dependency.Values {

    public var stage: Story.Stage {
        get { self[Story.Stage.Key.self] }
        set { self[Story.Stage.Key.self] = newValue }
    }

    public var format: Motion.Format {
        get { self[Motion.Format.Key.self] }
        set { self[Motion.Format.Key.self] = newValue }
    }

    public var moment: Story.Moment {
        get { self[Story.Moment.Key.self] }
        set { self[Story.Moment.Key.self] = newValue }
    }

    public var transition: Story.Transition {
        get { self[Story.Transition.Key.self] }
        set { self[Story.Transition.Key.self] = newValue }
    }

    public var gather: Story.Transition.Gather.Points {
        get { self[Story.Transition.Gather.Points.Key.self] }
        set { self[Story.Transition.Gather.Points.Key.self] = newValue }
    }

    public var lettering: [Picture.Element] {
        get { self[Story.Transition.Gather.Lettering.self] }
        set { self[Story.Transition.Gather.Lettering.self] = newValue }
    }

    public var camera: Story.Camera {
        get { self[Story.Camera.Key.self] }
        set { self[Story.Camera.Key.self] = newValue }
    }

    public var font: ISO.`14496`.`22`.FontFile? {
        get { self[Story.Font.Key.self] }
        set { self[Story.Font.Key.self] = newValue }
    }
}
