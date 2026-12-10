/*
 ShortcutSettings.swift
 Model

 Created by Takuto Nakamura on 2024/11/01.
 Copyright 2022 Takuto Nakamura (Kyome22)

 Licensed under the Apache License, Version 2.0 (the "License");
 you may not use this file except in compliance with the License.
 You may obtain a copy of the License at

 http://www.apache.org/licenses/LICENSE-2.0

 Unless required by applicable law or agreed to in writing, software
 distributed under the License is distributed on an "AS IS" BASIS,
 WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 See the License for the specific language governing permissions and
 limitations under the License.
*/

import DataSource
import Foundation
import Observation
import SpiceKey

@MainActor @Observable public final class ShortcutSettings: Composable {
    private let appStateClient: AppStateClient
    private let userDefaultsRepository: UserDefaultsRepository
    private let logService: LogService
    private let shortcutService: ShortcutService

    @ObservationIgnored private var task: Task<Void, Never>?

    public var shiftPatterns: [ShiftPattern]
    public var showShortcutPanel: Bool
    public let action: (Action) async -> Void

    public init(
        _ appDependencies: AppDependencies,
        shiftPatterns: [ShiftPattern]? = nil,
        showShortcutPanel: Bool? = nil,
        action: @escaping (Action) async -> Void = { _ in }
    ) {
        self.appStateClient = appDependencies.appStateClient
        self.userDefaultsRepository = .init(appDependencies.userDefaultsClient)
        self.logService = .init(appDependencies)
        self.shortcutService = .init(appDependencies)
        self.shiftPatterns = shiftPatterns ?? userDefaultsRepository.shiftPatterns
        self.showShortcutPanel = showShortcutPanel ?? userDefaultsRepository.showShortcutPanel
        self.action = action
    }

    public func reduce(_ action: Action) async {
        switch action {
        case let .viewAppeared(screenName):
            logService.notice(.screenView(name: screenName))
            if let shiftPatterns = appStateClient.withLock(\.shiftPatterns.latestValue) {
                self.shiftPatterns = shiftPatterns
            }
            task?.cancel()
            task = Task { [weak self, appStateClient] in
                let stream = appStateClient.withLock(\.shiftPatterns.stream)
                for await value in stream {
                    self?.shiftPatterns = value
                }
            }

        case .viewDisappeared:
            task?.cancel()
            task = nil

        case let .shortcutChanged(shiftPattern, keyCombination):
            let id = shiftPattern.shiftType.id
            if let keyCombination {
                shortcutService.updateShortcut(id: id, keyCombo: keyCombination)
            } else {
                shortcutService.removeShortcut(id: id)
            }

        case let .showShortcutPanelToggleSwitched(isOn):
            showShortcutPanel = isOn
            userDefaultsRepository.showShortcutPanel = isOn
        }
    }

    public enum Action: Sendable {
        case viewAppeared(String)
        case viewDisappeared
        case shortcutChanged(ShiftPattern, KeyCombination?)
        case showShortcutPanelToggleSwitched(Bool)
    }
}
