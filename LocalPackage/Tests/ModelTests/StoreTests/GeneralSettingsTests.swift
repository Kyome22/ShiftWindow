import AllocatedUnfairLock
import Foundation
import ServiceManagement
import Testing

@testable import DataSource
@testable import Model

struct GeneralSettingsTests {
    @MainActor @Test
    func send_viewAppeared_reloads_launch_at_login_changed_while_hidden() async {
        let isEnabled = AllocatedUnfairLock(initialState: true)
        let sut = GeneralSettings(.testDependencies(
            smAppServiceClient: testDependency(of: SMAppServiceClient.self) {
                $0.status = { isEnabled.withLock(\.self) ? .enabled : .notRegistered }
            }
        ))
        await sut.send(.viewAppeared("GeneralSettingsTests"))
        #expect(sut.launchAtLogin)
        isEnabled.withLock { $0 = false }
        await sut.send(.viewAppeared("GeneralSettingsTests"))
        #expect(!sut.launchAtLogin)
    }

    @MainActor @Test
    func send_launchAtLoginToggleSwitched_registration_succeeds_enables_launch_at_login() async {
        let currentStatus = AllocatedUnfairLock(initialState: SMAppService.Status.notRegistered)
        let sut = GeneralSettings(.testDependencies(
            smAppServiceClient: testDependency(of: SMAppServiceClient.self) {
                $0.status = { currentStatus.withLock(\.self) }
                $0.register = { currentStatus.withLock { $0 = .enabled } }
            }
        ))
        await sut.send(.launchAtLoginToggleSwitched(true))
        #expect(sut.launchAtLogin)
    }

    @MainActor @Test
    func send_launchAtLoginToggleSwitched_registration_fails_keeps_launch_at_login_disabled() async {
        let sut = GeneralSettings(.testDependencies(
            smAppServiceClient: testDependency(of: SMAppServiceClient.self) {
                $0.status = { .notRegistered }
                $0.register = { throw NSError(domain: "", code: kSMErrorInternalFailure) }
            }
        ))
        await sut.send(.launchAtLoginToggleSwitched(true))
        #expect(sut.launchAtLogin == false)
    }

    @MainActor @Test
    func send_checkForUpdatesToggleSwitched_disables_automatic_update_checks() async {
        let currentStatus = AllocatedUnfairLock(initialState: false)
        let sut = GeneralSettings(.testDependencies(
            spuUpdaterClient: testDependency(of: SPUUpdaterClient.self) {
                $0.automaticallyChecksForUpdates = {
                    currentStatus.withLock(\.self)
                }
                $0.setAutomaticallyChecksForUpdates = { value in
                    currentStatus.withLock { $0 = value }
                }
            }
        ))
        await sut.send(.checkForUpdatesToggleSwitched(false))
        #expect(sut.checkForUpdates == false)
    }

    @MainActor @Test
    func send_openSystemSettingsButtonTapped_opens_accessibility_settings() async {
        let calledURLs = AllocatedUnfairLock(initialState: [URL]())
        let sut = GeneralSettings(.testDependencies(
            nsWorkspaceClient: testDependency(of: NSWorkspaceClient.self) {
                $0.open = { url in
                    calledURLs.withLock { $0.append(url) }
                    return true
                }
            }
        ))
        await sut.send(.openSystemSettingsButtonTapped)
        let actual = calledURLs.withLock(\.self)
        #expect(actual == [URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!])
    }
}
