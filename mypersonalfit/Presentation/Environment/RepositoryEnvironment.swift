//
//  RepositoryEnvironment.swift
//  mypersonalfit
//

import SwiftUI

extension EnvironmentValues {
    /// Set to the real repository at the app root (`mypersonalfitApp`).
    /// Defaults to the mock so previews never hit the network.
    @Entry var programsRepository: any ProgramsRepository = MockProgramsRepository()
}
