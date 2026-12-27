import Dependency
import Picture
import Rational
import Story
import Testing
import Vector

@Suite
struct `Story.Camera Tests` {
    static let rig = Story.Camera.Rig(.wide)

    @Test
    func `a camera no one set stands on the wide frame with nothing pushed`() {
        @Dependency(\.camera) var camera
        #expect(camera.push == 0 && camera.zoom == 1)
        #expect(camera.centre == Self.rig.centre)
    }

    @Test
    func `the view is the frame over the zoom, about the subject`() {
        let subject = Picture.Plane.Point<2>([960, 540])
        let camera = Story.Camera(push: 0, zoom: 2, subject: subject, centre: subject, focus: subject)
        #expect(
            camera.view(of: .wide)
                == Picture.Plane.Rectangle(x: .quantized(480), y: .quantized(270), width: .quantized(960), height: .quantized(540))
        )
    }

    @Test
    func `a moment's camera looks at what it is given, and else at the rig's centre`() {
        let moment = Story.Moment(
            stage: Story.Stage(clock: .at(5), length: 10),
            framings: [Story.Framing.Cue(at: 0, framing: .close)]
        )
        let aside = Picture.Plane.Point<2>([100, 200])
        #expect(moment.camera(Self.rig).subject == Self.rig.centre)
        #expect(moment.camera(Self.rig, on: { _ in aside }).subject == aside)
        #expect(moment.camera(Self.rig).zoom == Story.Framing.close.zoom)
    }

    @Test
    func `a moment's camera glides from its first shot to its second`() {
        let near = Picture.Plane.Point<2>([100, 200])
        let far = Picture.Plane.Point<2>([500, 800])
        func camera(at time: Rational) -> Story.Camera {
            Story.Moment(
                stage: Story.Stage(clock: .at(time), length: 10),
                framings: [
                    Story.Framing.Cue(at: 0, framing: .on(near, zoom: 1)),
                    Story.Framing.Cue(at: 2, framing: .on(far, zoom: 3), span: 2),
                ]
            )
            .camera(Self.rig)
        }
        #expect(camera(at: 2).zoom == 1 && camera(at: 2).subject == near)
        let half = camera(at: 3)
        #expect(abs(half.zoom - 2) < 1e-6)
        #expect(abs(half.subject[0] - 300) < 1e-3 && abs(half.subject[1] - 500) < 1e-3)
        #expect(camera(at: 4).zoom == 3 && camera(at: 4).subject == far)
    }

    @Test
    func `a camera glides through its shots, and stands on its rig without any`() {
        let shots = [
            Story.Camera.Shot(at: 0, zoom: 1, subject: Self.rig.centre),
            Story.Camera.Shot(at: 2, zoom: 3, subject: Self.rig.focus, span: 2),
        ]
        #expect(([2, 4] as [Rational]).map { Story.Camera(Self.rig, push: 0, shots: shots, at: $0).zoom } == [1, 3])
        #expect(Story.Camera(Self.rig, push: 0, shots: shots, at: 4).subject == Self.rig.focus)
        let empty = Story.Camera(Self.rig, push: 0, shots: [], at: 4)
        #expect(empty.zoom == 1 && empty.subject == Self.rig.centre)
    }

    @Test
    func `a held framing keeps the shot before it`() {
        let near = Picture.Plane.Point<2>([100, 200])
        let framings = [Story.Framing.Cue(at: 0, framing: .on(near, zoom: 2)), Story.Framing.Cue(at: 1, framing: .held)]
        let still = Story.Moment(stage: .still, framings: framings)
        #expect(still.shots { _ in Self.rig.centre } == [Story.Camera.Shot(at: 0, zoom: 2, subject: near)])
        #expect(still.camera(Self.rig).zoom == 2 && still.camera(Self.rig).subject == near)
        let held = Story.Moment(stage: .still, framings: [Story.Framing.Cue(at: 0, framing: .held)])
        #expect(held.shots { _ in near } == [Story.Camera.Shot(at: 0, zoom: 1, subject: near)])
        #expect(held.camera(Self.rig).zoom == 1 && held.camera(Self.rig).subject == Self.rig.centre)
    }

    @Test
    func `a texture is as fine as its plane is near, and one held keeps its first`() {
        var camera = Story.Camera(push: 1, zoom: 2, subject: Self.rig.centre, centre: Self.rig.centre, focus: Self.rig.focus, closer: 0.25)
        #expect(camera.texture(depth: 0) == 0.5)
        #expect(camera.texture(depth: 4) == 0.25)
        camera.held = 8
        #expect(camera.texture(depth: 4) == 0.125 && camera.texture(depth: 0) == 0.125)
    }

    @Test
    func `a moment's shots begin with the opening given`() {
        let opening = Story.Camera.Shot(at: 0, zoom: 3, subject: Self.rig.centre)
        let moment = Story.Moment(stage: .still, framings: [Story.Framing.Cue(at: 2, framing: .close)])
        let shots = moment.shots({ _ in Self.rig.focus }, opening: opening)
        #expect(shots.map(\.at) == [0, 2])
        #expect(shots.first == opening)
    }

    @Test
    func `a lie moves a point by its scale and offset, and can move without scaling`() {
        let lie = Story.Lie(scale: 2, offset: Vector<2, Double>(x: 10, y: 20))
        #expect(lie.point(Picture.Plane.Point<2>([1, 3])) == Picture.Plane.Point<2>([12, 26]))
        #expect(lie.moved == Picture.Transform(rows: [[1, 0, 10], [0, 1, 20]]))
    }
}
