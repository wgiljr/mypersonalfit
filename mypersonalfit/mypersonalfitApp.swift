//
//  mypersonalfitApp.swift
//  mypersonalfit
//
//  Created by Wagner Gil Jr. on 10/15/25.
//

import SwiftUI

@main
struct mypersonalfitApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.programsRepository, DefaultProgramsRepository())
        }
    }
}
