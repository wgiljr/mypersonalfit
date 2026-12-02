//
//  SettingsView.swift
//  mypersonalfit
//
//  Created by Wagner Gil Jr. on 10/15/25.
//

import SwiftUI

struct SettingsView: View {
    var body: some View {
        #if DEBUG
        NavigationStack {
            List {
                Section("Developer") {
                    NavigationLink("Video playback PoC (MYP-7)") {
                        VideoPoCView()
                    }
                }
            }
            .navigationTitle("Settings")
        }
        #else
        Text("Settings")
        #endif
    }
}

#Preview {
    SettingsView()
}
