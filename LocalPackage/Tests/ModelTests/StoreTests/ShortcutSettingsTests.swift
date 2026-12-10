import AllocatedUnfairLock
import Foundation
import Testing

@testable import DataSource
@testable import Model

struct ShortcutSettingsTests {
    @MainActor @Test
    func send_viewAppeared_reflects_stored_shift_patterns() async {
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        appState.withLock { $0.shiftPatterns.send([ShiftPattern(shiftType: .topHalf)]) }
        let sut = ShortcutSettings(
            .testDependencies(appStateClient: .testDependency(appState)),
            shiftPatterns: []
        )
        await sut.send(.viewAppeared("Test"))
        #expect(sut.shiftPatterns.map(\.shiftType) == [.topHalf])
        await sut.send(.viewDisappeared)
    }

    @MainActor @Test
    func send_viewAppeared_shift_patterns_updated_reflects_updated_shift_patterns() async {
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        let sut = ShortcutSettings(
            .testDependencies(appStateClient: .testDependency(appState)),
            shiftPatterns: []
        )
        await sut.send(.viewAppeared("Test"))
        appState.withLock { $0.shiftPatterns.send([ShiftPattern(shiftType: .bottomHalf)]) }
        await waitUntil { sut.shiftPatterns.map(\.shiftType) == [.bottomHalf] }
        #expect(sut.shiftPatterns.map(\.shiftType) == [.bottomHalf])
        await sut.send(.viewDisappeared)
    }

    @MainActor @Test
    func send_shortcutChanged_key_combination_entered_registers_and_saves_shortcut() async {
        var shiftPattern = ShiftPattern(shiftType: .topHalf)
        shiftPattern.spiceKeyData = .init(ShiftType.topHalf.id, .init(.a, .cmd))
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        appState.withLock { [shiftPattern] in $0.shiftPatterns.send([shiftPattern]) }
        let registerCount = AllocatedUnfairLock(initialState: 0)
        let patternsWriteCount = AllocatedUnfairLock(initialState: 0)
        let sut = ShortcutSettings(.testDependencies(
            appStateClient: .testDependency(appState),
            spiceKeyClient: testDependency(of: SpiceKeyClient.self) {
                $0.register = { _ in registerCount.withLock { $0 += 1 } }
            },
            userDefaultsClient: testDependency(of: UserDefaultsClient.self) {
                $0.data = { _ in
                    var pattern = ShiftPattern(shiftType: .topHalf)
                    pattern.spiceKeyData = .init(ShiftType.topHalf.id, .init(.a, .cmd))
                    return try! JSONEncoder().encode([pattern])
                }
                $0.set = { _, key in
                    if key == .patterns {
                        patternsWriteCount.withLock { $0 += 1 }
                    }
                }
            }
        ))
        await sut.send(.shortcutChanged(.init(shiftType: .topHalf), .init(.b, .cmd)))
        #expect(registerCount.withLock(\.self) == 1)
        #expect(patternsWriteCount.withLock(\.self) == 1)
    }

    @MainActor @Test
    func send_shortcutChanged_key_combination_cleared_saves_removed_shortcut() async {
        var shiftPattern = ShiftPattern(shiftType: .topHalf)
        shiftPattern.spiceKeyData = .init(ShiftType.topHalf.id, .init(.a, .cmd))
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        appState.withLock { [shiftPattern] in $0.shiftPatterns.send([shiftPattern]) }
        let patternsWriteCount = AllocatedUnfairLock(initialState: 0)
        let sut = ShortcutSettings(.testDependencies(
            appStateClient: .testDependency(appState),
            userDefaultsClient: testDependency(of: UserDefaultsClient.self) {
                $0.data = { _ in
                    var pattern = ShiftPattern(shiftType: .topHalf)
                    pattern.spiceKeyData = .init(ShiftType.topHalf.id, .init(.a, .cmd))
                    return try! JSONEncoder().encode([pattern])
                }
                $0.set = { _, key in
                    if key == .patterns {
                        patternsWriteCount.withLock { $0 += 1 }
                    }
                }
            }
        ))
        await sut.send(.shortcutChanged(.init(shiftType: .topHalf), nil))
        #expect(patternsWriteCount.withLock(\.self) == 1)
    }
}
