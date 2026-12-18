import Foundation
import Observation

@Observable final class WorkoutViewModel {
    let mission: Mission
    let restricted: Set<String>
    var exercises: [Exercise]
    var index = 0
    var sets = 1
    var actual = 0
    var actualSets = 1
    var results: [String] = []
    var notes = ""
    var prePain = 0
    var postPain = 0
    var startedAt: Date?
    var activeSince: Date?
    var elapsed: TimeInterval = 0
    var restUntil: Date?
    var restRemaining: TimeInterval = 0
    var readyToProgress = false
    init(mission: Mission, restrictions: [String] = []) {
        self.mission = mission
        restricted = Set(restrictions)
        exercises = mission.exercises.compactMap(TrainingPlan.exercise).filter { !restrictions.contains($0.id) }
        actual = exercises.first?.amounts.first ?? 0
    }
    var current: Exercise? { index < exercises.count ? exercises[index] : nil }
    var finished: Bool { index >= exercises.count }
    func start(now: Date = .now) {
        guard startedAt == nil else { return }
        startedAt = now; activeSince = now
    }
    func pause(now: Date = .now) {
        if let activeSince { elapsed += max(0, now.timeIntervalSince(activeSince)) }
        activeSince = nil
        if let restUntil { restRemaining = max(0, restUntil.timeIntervalSince(now)); self.restUntil = nil }
    }
    func resume(now: Date = .now) {
        guard startedAt != nil, activeSince == nil else { return }
        activeSince = now
        if restRemaining > 0 { restUntil = now.addingTimeInterval(restRemaining); restRemaining = 0 }
    }
    func seconds(now: Date = .now) -> Int { Int(elapsed + (activeSince.map { max(0, now.timeIntervalSince($0)) } ?? 0)) }
    func restSeconds(now: Date = .now) -> Int { max(0, Int(ceil(restUntil?.timeIntervalSince(now) ?? restRemaining))) }
    func skipRest() { restUntil = nil; restRemaining = 0 }
    func log(skipped: Bool, now: Date = .now) {
        guard let exercise = current else { return }
        results.append("\(exercise.name): " + (skipped ? "skipped" : "\(actualSets) set(s), \(actual) \(exercise.seconds ? "sec" : "reps")\(exercise.perSide ? " per side" : "")"))
        index += 1; actualSets = 1
        actual = current?.amounts.first ?? 0
        if !finished && !skipped { restUntil = now.addingTimeInterval(60) }
    }
    func substitute(_ exercise: Exercise) {
        guard current != nil, !restricted.contains(exercise.id) else { return }
        exercises[index] = exercise; actual = exercise.amounts.first ?? 0; actualSets = 1
    }
}
