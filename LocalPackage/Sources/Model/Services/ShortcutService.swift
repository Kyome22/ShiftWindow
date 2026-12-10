/*
 ShortcutService.swift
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
import SpiceKey

struct ShortcutService {
    private let appStateClient: AppStateClient
    private let spiceKeyClient: SpiceKeyClient
    private let sceneMessengerClient: SceneMessengerClient
    private let userDefaultsRepository: UserDefaultsRepository

    init(_ appDependencies: AppDependencies) {
        self.appStateClient = appDependencies.appStateClient
        self.spiceKeyClient = appDependencies.spiceKeyClient
        self.sceneMessengerClient = appDependencies.sceneMessengerClient
        userDefaultsRepository = .init(appDependencies.userDefaultsClient)
    }

    func initializeShortcuts() {
        let shiftPatterns = userDefaultsRepository.shiftPatterns
        appStateClient.send(\.shiftPatterns, shiftPatterns)
        shiftPatterns.forEach { shiftPattern in
            guard let keyCombo = shiftPattern.spiceKeyData?.keyCombination else { return }
            let spiceKey = SpiceKey(keyCombo) { [appStateClient, userDefaultsRepository, sceneMessengerClient] in
                if userDefaultsRepository.showShortcutPanel {
                    sceneMessengerClient.openShortcutPanelItem(.shortcutPanel, ShortcutPanelItem(keyEquivalent: keyCombo.string))
                }
                appStateClient.send(\.shiftTypes, shiftPattern.shiftType)
            } keyUpHandler: { [sceneMessengerClient] in
                sceneMessengerClient.closeShortcutPanelItem(.shortcutPanel)
            }
            spiceKeyClient.register(spiceKey)
            shiftPattern.spiceKeyData?.spiceKey = spiceKey
        }
    }

    func updateShortcut(id: String, keyCombo: KeyCombination) {
        guard var shiftPatterns = appStateClient.withLock(\.shiftPatterns.latestValue),
              let index = shiftPatterns.firstIndex(where: { $0.shiftType.id == id }) else {
            return
        }
        let shiftType = shiftPatterns[index].shiftType
        let spiceKey = SpiceKey(keyCombo) { [appStateClient, userDefaultsRepository, sceneMessengerClient] in
            if userDefaultsRepository.showShortcutPanel {
                sceneMessengerClient.openShortcutPanelItem(.shortcutPanel, ShortcutPanelItem(keyEquivalent: keyCombo.string))
            }
            appStateClient.send(\.shiftTypes, shiftType)
        } keyUpHandler: { [sceneMessengerClient] in
            sceneMessengerClient.closeShortcutPanelItem(.shortcutPanel)
        }
        spiceKeyClient.register(spiceKey)
        shiftPatterns[index].spiceKeyData = SpiceKeyData(id, keyCombo.key, keyCombo.modifierFlags, spiceKey)
        appStateClient.send(\.shiftPatterns, shiftPatterns)
        userDefaultsRepository.shiftPatterns = shiftPatterns
    }

    func removeShortcut(id: String) {
        guard var shiftPatterns = appStateClient.withLock(\.shiftPatterns.latestValue),
              let index = shiftPatterns.firstIndex(where: { $0.shiftType.id == id }) else {
            return
        }
        if let spiceKey = shiftPatterns[index].spiceKeyData?.spiceKey {
            spiceKeyClient.unregister(spiceKey)
        }
        shiftPatterns[index].spiceKeyData = nil
        appStateClient.send(\.shiftPatterns, shiftPatterns)
        userDefaultsRepository.shiftPatterns = shiftPatterns
    }
}
