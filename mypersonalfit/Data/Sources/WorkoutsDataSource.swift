//
//  WorkoutsDataSource.swift
//  mypersonalfit
//

import Foundation

/// A place workouts can be read from. Repositories depend on this, not on a specific backend:
/// `SupabaseWorkoutsDataSource` is the remote one today; a local (offline) store can conform later.
protocol WorkoutsDataSource {
    func fetchWorkouts() async throws -> [Workout]
}
