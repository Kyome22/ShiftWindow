import AllocatedUnfairLock
import Foundation
import Testing

@testable import DataSource
@testable import Model

struct ShortcutServiceTests {
    @Test
    func initializeShortcuts_registers_saved_shortcuts() {
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        let count = AllocatedUnfairLock(initialState: 0)
        let sut = ShortcutService(.testDependencies(
            appStateClient: .testDependency(appState),
            spiceKeyClient: testDependency(of: SpiceKeyClient.self) {
                $0.register = { _ in count.withLock { $0 += 1 } }
            },
            userDefaultsClient: testDependency(of: UserDefaultsClient.self) {
                $0.data = { _ in
                    var pattern = ShiftPattern(shiftType: .topHalf)
                    pattern.spiceKeyData = .init(ShiftType.topHalf.id, .init(.a, .cmd))
                    return try! JSONEncoder().encode([pattern])
                }
            }
        ))
        sut.initializeShortcuts()
        let actual = count.withLock(\.self)
        #expect(actual == 1)
    }

    @Test
    func updateShortcut_matching_pattern_exists_sets_shortcut() {
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        appState.withLock {
            $0.shiftPatterns.send([
                ShiftPattern(shiftType: .topHalf),
                ShiftPattern(shiftType: .bottomHalf),
            ])
        }
        let sut = ShortcutService(.testDependencies(
            appStateClient: .testDependency(appState)
        ))
        sut.updateShortcut(id: ShiftType.bottomHalf.id, keyCombo: .init(.b, .cmd))
        let actual = appState.withLock(\.shiftPatterns.latestValue)?.map { $0.spiceKeyData != nil }
        #expect(actual == [false, true])
    }

    @Test
    func updateShortcut_no_matching_pattern_does_not_register_shortcut() {
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        appState.withLock { $0.shiftPatterns.send([ShiftPattern(shiftType: .topHalf)]) }
        let registerCount = AllocatedUnfairLock(initialState: 0)
        let sut = ShortcutService(.testDependencies(
            appStateClient: .testDependency(appState),
            spiceKeyClient: testDependency(of: SpiceKeyClient.self) {
                $0.register = { _ in registerCount.withLock { $0 += 1 } }
            }
        ))
        sut.updateShortcut(id: ShiftType.bottomHalf.id, keyCombo: .init(.b, .cmd))
        #expect(registerCount.withLock(\.self) == 0)
    }

    @Test
    func removeShortcut_matching_pattern_exists_removes_shortcut() {
        var shiftPattern = ShiftPattern(shiftType: .topHalf)
        shiftPattern.spiceKeyData = .init(ShiftType.topHalf.id, .init(.a, .cmd))
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        appState.withLock { [shiftPattern] in $0.shiftPatterns.send([shiftPattern]) }
        let sut = ShortcutService(.testDependencies(
            appStateClient: .testDependency(appState)
        ))
        sut.removeShortcut(id: ShiftType.topHalf.id)
        let actual = appState.withLock(\.shiftPatterns.latestValue)?.map { $0.spiceKeyData != nil }
        #expect(actual == [false])
    }
}
