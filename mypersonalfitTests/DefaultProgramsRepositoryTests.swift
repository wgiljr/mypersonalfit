//
//  DefaultProgramsRepositoryTests.swift
//  mypersonalfitTests
//

import XCTest
@testable import mypersonalfit

final class DefaultProgramsRepositoryTests: XCTestCase {
    private struct FakeWorkoutsDataSource: WorkoutsDataSource {
        var result: Result<[Workout], Error>

        func fetchWorkouts() async throws -> [Workout] {
            try result.get()
        }
    }

    private struct SourceFailure: Error {}

    private func workout(_ id: String) -> Workout {
        Workout(
            id: id,
            title: id,
            durationMinutes: 20,
            level: .beginner,
            category: .strength,
            estimatedCalories: 150,
            trainerName: "Trainer",
            imageName: "WorkoutCore"
        )
    }

    func testFeaturesFirstWorkoutAndListsTheRestAsPopular() async throws {
        let remote = FakeWorkoutsDataSource(result: .success([workout("a"), workout("b"), workout("c")]))
        let repository = DefaultProgramsRepository(remote: remote)

        let home = try await repository.fetchHome()

        XCTAssertEqual(home.featured.workout.id, "a")
        XCTAssertEqual(home.popularWorkouts.map(\.id), ["b", "c"])
    }

    func testThrowsWhenThereAreNoWorkouts() async {
        let repository = DefaultProgramsRepository(remote: FakeWorkoutsDataSource(result: .success([])))
        do {
            _ = try await repository.fetchHome()
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? DefaultProgramsRepository.RepositoryError, .noWorkouts)
        }
    }

    func testPropagatesDataSourceErrors() async {
        let repository = DefaultProgramsRepository(remote: FakeWorkoutsDataSource(result: .failure(SourceFailure())))
        do {
            _ = try await repository.fetchHome()
            XCTFail("Expected an error")
        } catch {
            XCTAssertTrue(error is SourceFailure)
        }
    }
}
