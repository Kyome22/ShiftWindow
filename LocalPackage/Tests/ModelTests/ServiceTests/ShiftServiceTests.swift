import AppKit
import DataSource
import Testing

@testable import Model

struct ShiftServiceTests {
    @Test
    func getValidFrame_main_screen_unavailable_returns_nil() async {
        let sut = ShiftService(.testDependencies())
        let actual = await sut.getValidFrame()
        #expect(actual == nil)
    }

    @Test
    func getValidFrame_display_id_unavailable_returns_nil() async {
        let sut = ShiftService(.testDependencies(
            nsScreenClient: testDependency(of: NSScreenClient.self) {
                $0.mainScreen = { NSScreen() }
            }
        ))
        let actual = await sut.getValidFrame()
        #expect(actual == nil)
    }

    @Test
    func getValidFrame_dock_at_bottom_returns_valid_frame() async {
        let sut = ShiftService(.testDependencies(
            cgDirectDisplayClient: testDependency(of: CGDirectDisplayClient.self) {
                $0.bounds = { _ in CGRect(x: 0, y: 0, width: 100, height: 100) }
            },
            nsAppClient: testDependency(of: NSAppClient.self) {
                $0.mainMenu = { NSMenuMock() }
            },
            nsScreenClient: testDependency(of: NSScreenClient.self) {
                $0.mainScreen = { NSScreen() }
                $0.deviceDescription = { _ in [NSDeviceDescriptionKey(.screenNumber): CGDirectDisplayID(1)] }
                $0.visibleFrame = { _ in NSRect(x: 0, y: 0, width: 100, height: 95) }
            }
        ))
        let actual = await sut.getValidFrame()
        #expect(actual == CGRect(x: 0, y: 5, width: 100, height: 95))
    }

    @Test
    func getValidFrame_dock_at_right_returns_valid_frame() async {
        let sut = ShiftService(.testDependencies(
            cgDirectDisplayClient: testDependency(of: CGDirectDisplayClient.self) {
                $0.bounds = { _ in CGRect(x: 0, y: 0, width: 100, height: 100) }
            },
            nsAppClient: testDependency(of: NSAppClient.self) {
                $0.mainMenu = { NSMenuMock() }
            },
            nsScreenClient: testDependency(of: NSScreenClient.self) {
                $0.mainScreen = { NSScreen() }
                $0.deviceDescription = { _ in [NSDeviceDescriptionKey(.screenNumber): CGDirectDisplayID(1)] }
                $0.visibleFrame = { _ in NSRect(x: 0, y: 0, width: 95, height: 95) }
            }
        ))
        let actual = await sut.getValidFrame()
        #expect(actual == CGRect(x: 0, y: 5, width: 94, height: 95))
    }

    @Test
    func getValidFrame_dock_at_left_returns_valid_frame() async {
        let sut = ShiftService(.testDependencies(
            cgDirectDisplayClient: testDependency(of: CGDirectDisplayClient.self) {
                $0.bounds = { _ in CGRect(x: 0, y: 0, width: 100, height: 100) }
            },
            nsAppClient: testDependency(of: NSAppClient.self) {
                $0.mainMenu = { NSMenuMock() }
            },
            nsScreenClient: testDependency(of: NSScreenClient.self) {
                $0.mainScreen = { NSScreen() }
                $0.deviceDescription = { _ in [NSDeviceDescriptionKey(.screenNumber): CGDirectDisplayID(1)] }
                $0.visibleFrame = { _ in NSRect(x: 5, y: 0, width: 95, height: 95) }
            }
        ))
        let actual = await sut.getValidFrame()
        #expect(actual == CGRect(x: 6, y: 5, width: 94, height: 95))
    }

    @Test
    func makeNewFrame_negative_width_returns_nil() async {
        let sut = ShiftService(.testDependencies())
        let actual = await sut.makeNewFrame(shiftType: .maximize, validFrame: CGRect(x: 0, y: 0, width: -1, height: 0))
        #expect(actual == nil)
    }

    @Test
    func makeNewFrame_negative_height_returns_nil() async {
        let sut = ShiftService(.testDependencies())
        let actual = await sut.makeNewFrame(shiftType: .maximize, validFrame: CGRect(x: 0, y: 0, width: 0, height: -1))
        #expect(actual == nil)
    }

    @Test(arguments: [
        .init(input: .topHalf, expect: CGRect(x: 0, y: 0, width: 100, height: 50)),
        .init(input: .bottomHalf, expect: CGRect(x: 0, y: 50, width: 100, height: 50)),
        .init(input: .leftHalf, expect: CGRect(x: 0, y: 0, width: 50, height: 100)),
        .init(input: .rightHalf, expect: CGRect(x: 50, y: 0, width: 50, height: 100)),
        .init(input: .leftThird, expect: CGRect(x: 0, y: 0, width: 33, height: 100)),
        .init(input: .leftTwoThirds, expect: CGRect(x: 0, y: 0, width: 66, height: 100)),
        .init(input: .middleThird, expect: CGRect(x: 33, y: 0, width: 33, height: 100)),
        .init(input: .rightTwoThirds, expect: CGRect(x: 33, y: 0, width: 67, height: 100)),
        .init(input: .rightThird, expect: CGRect(x: 66, y: 0, width: 34, height: 100)),
    ] as [MakeNewFrameProperty])
    func makeNewFrame_positive_size_returns_adjusted_frame(_ property: MakeNewFrameProperty) async {
        let sut = ShiftService(.testDependencies())
        let actual = await sut.makeNewFrame(shiftType: property.input, validFrame: CGRect(x: 0, y: 0, width: 100, height: 100))
        #expect(actual == property.expect)
    }
}

struct MakeNewFrameProperty {
    var input: ShiftType
    var expect: CGRect
}

fileprivate class NSMenuMock: NSMenu {
    override var menuBarHeight: CGFloat { 5 }
}
