import XCTest
@testable import Ferry

/// The profile photo editor's framing (the Web's photo-crop.js geometry; Android's PhotoCropTest has the same cases).
final class PhotoCropTests: XCTestCase {
    private let crop = PhotoCrop(width: 400, height: 300)

    private func assertCorners(_ expected: [(Double, Double)], _ frame: PhotoFrame, of shape: PhotoCrop? = nil,
                               file: StaticString = #filePath, line: UInt = #line) {
        let actual = (shape ?? crop).corners(frame)
        XCTAssertEqual(actual.count, expected.count, file: file, line: line)
        for (e, a) in zip(expected, actual) {
            XCTAssertEqual(a.x, e.0, accuracy: 1e-6, file: file, line: line)
            XCTAssertEqual(a.y, e.1, accuracy: 1e-6, file: file, line: line)
        }
    }

    func testAtFirstTheSquareCoversTheShorterSideInTheMiddle() {
        let frame = crop.centered()
        XCTAssertEqual(frame, PhotoFrame(cx: 200, cy: 150, zoom: 1, degrees: 0))
        XCTAssertEqual(crop.side(frame), 300, accuracy: 1e-9)
        assertCorners([(50, 0), (350, 0), (350, 300), (50, 300)], frame)
    }

    func testZoomShrinksTheSourceSquareAndStaysWithinRange() {
        let zoomed = crop.zoomed(crop.centered(), 2)
        XCTAssertEqual(crop.side(zoomed), 150, accuracy: 1e-9)
        assertCorners([(125, 75), (275, 75), (275, 225), (125, 225)], zoomed)
        XCTAssertEqual(crop.zoomed(crop.centered(), 5).zoom, PhotoCrop.maxZoom)
        XCTAssertEqual(crop.zoomed(crop.centered(), 0.5).zoom, PhotoCrop.minZoom)
    }

    func testDraggingMovesThePhotoWithTheFinger() {
        // 100 screen points show the 300-pixel square: dragging 10 to the right reveals 30 source pixels on the left.
        let right = crop.panned(crop.centered(), dx: 10, dy: 0, view: 100)
        XCTAssertEqual(right.cx, 170, accuracy: 1e-9)
        XCTAssertEqual(right.cy, 150, accuracy: 1e-9)
        assertCorners([(20, 0), (320, 0), (320, 300), (20, 300)], right)
        // Turned a quarter clockwise, the source's +y side is on the screen's left.
        let moved = crop.panned(crop.zoomed(crop.turned(crop.centered(), 90), 2), dx: 10, dy: 0, view: 100)
        XCTAssertEqual(moved.cx, 200, accuracy: 1e-9)
        XCTAssertEqual(moved.cy, 165, accuracy: 1e-9)
    }

    func testClampingNeverLetsTheSquareLeaveTheSource() {
        XCTAssertEqual(crop.panned(crop.centered(), dx: 1e6, dy: 0, view: 100).cx, 150, accuracy: 1e-9) // left edge at 0
        XCTAssertEqual(crop.panned(crop.centered(), dx: 0, dy: -1e6, view: 100).cy, 150, accuracy: 1e-9) // no room at 100 %
        let shapes = [PhotoCrop(width: 400, height: 300), PhotoCrop(width: 300, height: 900), PhotoCrop(width: 1, height: 1),
                      PhotoCrop(width: 1024, height: 17)]
        let drags: [(Double, Double)] = [(1e6, 1e6), (-1e6, 1e6), (1e6, -1e6), (-1e6, -1e6), (7, -3)]
        for shape in shapes {
            for degrees in stride(from: -180.0, through: 180.0, by: 15) {
                for zoom in [1, 1.37, 2, 3] {
                    for (dx, dy) in drags {
                        let frame = shape.panned(shape.zoomed(shape.turned(shape.centered(), degrees), zoom), dx: dx, dy: dy, view: 100)
                        // All four corners inside: the convex square, and the circle within it, show no empty area.
                        for corner in shape.corners(frame) {
                            XCTAssertTrue(corner.x >= -1e-6 && corner.x <= shape.width + 1e-6 && corner.y >= -1e-6 && corner.y <= shape.height + 1e-6,
                                          "\(degrees)° \(zoom)x (\(corner.x), \(corner.y))")
                        }
                    }
                }
            }
        }
    }

    func testAnyAngleCoversTheShorterSideAtFullZoomOut() {
        let diagonal = crop.turned(crop.centered(), 45)
        XCTAssertEqual(crop.side(diagonal), 300 / 2.0.squareRoot(), accuracy: 1e-9)
        let ys = crop.corners(diagonal).map { $0.y }
        XCTAssertEqual(ys.min() ?? -1, 0, accuracy: 1e-6)
        XCTAssertEqual(ys.max() ?? -1, 300, accuracy: 1e-6)
        // A quarter turn swaps which source edge is on top: the shown top-left is the source's bottom-left.
        assertCorners([(50, 300), (50, 0), (350, 0), (350, 300)], crop.turned(crop.centered(), 90))
    }

    func testRotateButtonStepsAQuarterClockwiseLikeTheWeb() {
        var frame = crop.centered(), angles: [Double] = []
        for _ in 0..<6 { angles.append(frame.degrees); frame = crop.rotatedClockwise(frame) }
        XCTAssertEqual(angles, [0, 90, 180, -90, 0, 90])
        XCTAssertEqual(crop.rotatedClockwise(crop.turned(crop.centered(), 135)).degrees, -135)
        XCTAssertEqual(crop.turned(crop.centered(), 400).degrees, 180)
    }
}
