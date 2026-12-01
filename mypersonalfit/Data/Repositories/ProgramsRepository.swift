//
//  ProgramsRepository.swift
//  mypersonalfit
//

import Foundation

protocol ProgramsRepository {
    func fetchHome() async throws -> ProgramsHome
}

struct MockProgramsRepository: ProgramsRepository {
    private let dataSource = MockProgramsDataSource()

    func fetchHome() async throws -> ProgramsHome {
        try await dataSource.fetchHome()
    }
}

/// Builds the Programs home from workouts. Callers only see `ProgramsRepository`; which data source
/// backs it (remote today, a local/offline store later) is decided here, not by the ViewModel.
/// Until the real API exists (MYP-9), the first workout is featured and the rest are popular.
struct DefaultProgramsRepository: ProgramsRepository {
    enum RepositoryError: Error, Equatable {
        case noWorkouts
    }

    private let remote: any WorkoutsDataSource

    init(remote: any WorkoutsDataSource = SupabaseWorkoutsDataSource()) {
        self.remote = remote
    }

    func fetchHome() async throws -> ProgramsHome {
        let workouts = try await remote.fetchWorkouts()
        guard let featured = workouts.first else { throw RepositoryError.noWorkouts }

        return ProgramsHome(
            // No signed-in user yet; replaced by the user's display name with auth.
            userName: "Athlete",
            featured: FeaturedWorkout(workout: featured, badge: "TODAY'S PICK"),
            categories: WorkoutCategory.allCases,
            popularWorkouts: Array(workouts.dropFirst())
        )
    }
}
