import AllocatedUnfairLock
import Foundation
import Testing

@testable import DataSource
@testable import Model

struct ShortcutServiceTests {
    @Test
    func initializeShortcuts() {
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
    func getIndex_正しくIndexが取得される() async {
        let appState = AllocatedUnfairLock<AppState>(initialState: .init())
        appState.withLock {
            $0.shiftPatterns.send([
                ShiftPattern(shiftType: .topHalf),
                ShiftPattern(shiftType: .bottomHalf),
                ShiftPattern(shiftType: .leftHalf),
            ])
        }
        let sut = ShortcutService(.testDependencies(
            appStateClient: .testDependency(appState)
        ))
        let actual = sut.getIndex(id: ShiftType.bottomHalf.id)
        #expect(actual == 1)
    }
}
