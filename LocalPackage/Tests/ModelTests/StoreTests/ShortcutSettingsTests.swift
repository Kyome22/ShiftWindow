import AllocatedUnfairLock
import Foundation
import Testing

@testable import DataSource
@testable import Model

struct ShortcutSettingsTests {
    @MainActor @Test
    func send_onUpdateShortcut_ショートカットが入力された_ショートカットが設定される() async {
        var shiftPattern = ShiftPattern(shiftType: .topHalf)
        shiftPattern.spiceKeyData = .init(ShiftType.topHalf.id, .init(.a, .cmd))
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        appState.withLock { [shiftPattern] in $0.shiftPatterns.send([shiftPattern]) }
        let registerCount = AllocatedUnfairLock(initialState: 0)
        let setDataCount = AllocatedUnfairLock(initialState: 0)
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
                $0.setData = { value, key in
                    if key == .patterns {
                        setDataCount.withLock { $0 += 1 }
                    }
                }
            }
        ))
        await sut.send(.onUpdateShortcut(.init(shiftType: .topHalf), .init(.b, .cmd)))
        #expect(registerCount.withLock(\.self) == 1)
        #expect(setDataCount.withLock(\.self) == 1)
    }

    @MainActor @Test
    func send_onUpdateShortcut_ショートカット削除ボタンが押された_ショートカットが削除される() async {
        var shiftPattern = ShiftPattern(shiftType: .topHalf)
        shiftPattern.spiceKeyData = .init(ShiftType.topHalf.id, .init(.a, .cmd))
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        appState.withLock { [shiftPattern] in $0.shiftPatterns.send([shiftPattern]) }
        let setDataCount = AllocatedUnfairLock(initialState: 0)
        let sut = ShortcutSettings(.testDependencies(
            appStateClient: .testDependency(appState),
            userDefaultsClient: testDependency(of: UserDefaultsClient.self) {
                $0.data = { _ in
                    var pattern = ShiftPattern(shiftType: .topHalf)
                    pattern.spiceKeyData = .init(ShiftType.topHalf.id, .init(.a, .cmd))
                    return try! JSONEncoder().encode([pattern])
                }
                $0.setData = { value, key in
                    if key == .patterns {
                        setDataCount.withLock { $0 += 1 }
                    }
                }
            }
        ))
        await sut.send(.onUpdateShortcut(.init(shiftType: .topHalf), nil))
        #expect(setDataCount.withLock(\.self) == 1)
    }
}
