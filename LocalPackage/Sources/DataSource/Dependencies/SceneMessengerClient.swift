/*
 SceneMessengerClient.swift
 DataSource

 Created by Takuto Nakamura on 2025/01/07.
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

import SceneMessenger

public struct SceneMessengerClient: DependencyClient {
    public var openShortcutPanelItem: @Sendable (SceneItemKey<ShortcutPanelItem>, ShortcutPanelItem) -> Void
    public var closeShortcutPanelItem: @Sendable (SceneItemKey<ShortcutPanelItem>) -> Void

    public static let liveValue = Self(
        openShortcutPanelItem: { SceneMessenger.open($0, item: $1) },
        closeShortcutPanelItem: { SceneMessenger.close($0) }
    )

    public static let testValue = Self(
        openShortcutPanelItem: { _, _ in },
        closeShortcutPanelItem: { _ in }
    )
}
