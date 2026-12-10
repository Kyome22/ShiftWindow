/*
 NSScreenClient.swift
 DataSource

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

import AppKit

public struct NSScreenClient: DependencyClient {
    public var mainScreen: @Sendable () -> NSScreen?
    public var deviceDescription: @Sendable (NSScreen) -> [NSDeviceDescriptionKey: Any]
    public var visibleFrame: @Sendable (NSScreen) -> NSRect

    public static let liveValue = Self(
        mainScreen: { NSScreen.main },
        deviceDescription: { $0.deviceDescription },
        visibleFrame: { $0.visibleFrame }
    )

    public static let testValue = Self(
        mainScreen: { nil },
        deviceDescription: { _ in [:] },
        visibleFrame: { _ in .zero }
    )
}
