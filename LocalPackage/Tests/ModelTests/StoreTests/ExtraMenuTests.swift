import AllocatedUnfairLock
import DataSource
import Foundation
import Testing

@testable import Model

struct ExtraMenuTests {
    @MainActor @Test
    func send_hideDesktopIconsToggleSwitched_toggle_succeeds_hides_icons() async {
        let sut = ExtraMenu(.testDependencies(
            executeClient: testDependency(of: ExecuteClient.self) {
                $0.toggleIconsVisible = { _ in }
            }
        ))
        await sut.send(.hideDesktopIconsToggleSwitched(true))
        #expect(sut.hideIcons)
    }

    @MainActor @Test
    func send_hideDesktopIconsToggleSwitched_toggle_fails_keeps_icons_visible() async {
        let sut = ExtraMenu(.testDependencies(
            executeClient: testDependency(of: ExecuteClient.self) {
                $0.toggleIconsVisible = { _ in throw CocoaError(.fileNoSuchFile) }
            }
        ))
        await sut.send(.hideDesktopIconsToggleSwitched(true))
        #expect(sut.hideIcons == false)
    }

    @MainActor @Test
    func send_checkForUpdatesButtonTapped_checks_for_updates() async {
        let count = AllocatedUnfairLock(initialState: 0)
        let sut = ExtraMenu(.testDependencies(
            spuUpdaterClient: testDependency(of: SPUUpdaterClient.self) {
                $0.checkForUpdates = { count.withLock { $0 += 1 } }
            }
        ))
        await sut.send(.checkForUpdatesButtonTapped)
        #expect(count.withLock(\.self) == 1)
    }

    @MainActor @Test
    func send_settingsButtonTapped_activates_app_and_opens_settings() async {
        let callStack = AllocatedUnfairLock<[String]>(initialState: [])
        let sut = ExtraMenu(.testDependencies(
            nsAppClient: testDependency(of: NSAppClient.self) {
                $0.activate = { value in
                    callStack.withLock { $0.append("activate: \(value)") }
                }
            }
        ))
        let openSettings = OpenSettingsActionWrapper {
            callStack.withLock { $0.append("openSettings") }
        }
        await sut.send(.settingsButtonTapped(openSettings))
        #expect(callStack.withLock(\.self) == [
            "activate: true",
            "openSettings",
        ])
    }

    @MainActor @Test
    func send_aboutButtonTapped_activates_app_and_shows_about_panel() async {
        let callStack = AllocatedUnfairLock(initialState: [String]())
        let sut = ExtraMenu(.testDependencies(
            nsAppClient: testDependency(of: NSAppClient.self) {
                $0.activate = { _ in callStack.withLock { $0.append("activate") } }
                $0.orderFrontStandardAboutPanel = { _ in
                    callStack.withLock { $0.append("orderFrontStandardAboutPanel") }
                }
            }
        ))
        await sut.send(.aboutButtonTapped)
        #expect(callStack.withLock(\.self) == ["activate", "orderFrontStandardAboutPanel"])
    }

    @MainActor @Test
    func send_quitButtonTapped_terminates_app() async {
        let count = AllocatedUnfairLock(initialState: 0)
        let sut = ExtraMenu(.testDependencies(
            nsAppClient: testDependency(of: NSAppClient.self) {
                $0.terminate = { _ in count.withLock { $0 += 1 } }
            }
        ))
        await sut.send(.quitButtonTapped)
        #expect(count.withLock(\.self) == 1)
    }
}
