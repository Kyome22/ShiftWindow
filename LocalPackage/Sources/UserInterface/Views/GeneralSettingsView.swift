/*
 GeneralSettingsView.swift
 UserInterface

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
import Model
import SwiftUI

struct GeneralSettingsView: View {
    @StateObject var store: GeneralSettings

    var body: some View {
        Form {
            Section {
                Toggle(isOn: Binding<Bool>(
                    get: { store.launchAtLogin },
                    asyncSet: { await store.send(.launchAtLoginToggleSwitched($0)) }
                )) {
                    Text("AutomaticallyLaunchAtLogin", bundle: .module)
                }
            } header: {
                Text("launch", bundle: .module)
            }
            Section {
                Toggle(isOn: Binding<Bool>(
                    get: { store.checkForUpdates },
                    asyncSet: { await store.send(.checkForUpdatesToggleSwitched($0)) }
                )) {
                    Text("AutomaticallyCheckForUpdates", bundle: .module)
                }
            } header: {
                Text("update", bundle: .module)
            }
            Section {
                VStack {
                    Text("permissionExplain", bundle: .module)
                        .foregroundStyle(.secondary)
                    HStack {
                        Spacer()
                        Button {
                            Task {
                                await store.send(.openSystemSettingsButtonTapped)
                            }
                        } label: {
                            Text("openSystemSettings", bundle: .module)
                        }
                    }
                }
            } header: {
                Text("permission", bundle: .module)
            }
        }
        .formStyle(.grouped)
        .task {
            await store.send(.viewAppeared(String(describing: Self.self)))
        }
    }
}

extension GeneralSettings: ObservableObject {}
