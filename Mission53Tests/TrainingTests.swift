import XCTest
import SwiftData
@testable import Mission53

final class TrainingTests: XCTestCase {
    func testScheduleAndLibrary() {
        XCTAssertEqual(TrainingPlan.missions.count,28)
        XCTAssertEqual(Set(TrainingPlan.missions.map(\.day)),Set(1...28))
        XCTAssertEqual(TrainingPlan.missions.map(\.week).filter { $0 == 4 }.count,7)
        for day in TrainingPlan.missions {
            XCTAssertTrue(day.exercises.allSatisfy { TrainingPlan.exercise($0) != nil })
        }
        XCTAssertEqual(TrainingPlan.nextDay(completed:[1,3]),2)
        XCTAssertNil(TrainingPlan.nextDay(completed:Set(1...28)))
    }
    func testConservativeProgressionAndRestrictions() {
        let mission = TrainingPlan.missions[21]
        XCTAssertEqual(TrainingPlan.options(for:mission,clearedProgression:false),1)
        XCTAssertEqual(TrainingPlan.options(for:mission,clearedProgression:true),3)
        let model=WorkoutViewModel(mission:mission,restrictions:["push"])
        XCTAssertFalse(model.exercises.contains { $0.id == "push" })
        if let push=TrainingPlan.exercise("push") {
            model.substitute(push)
            XCTAssertFalse(model.exercises.contains { $0.id == "push" })
        }
    }
    func testTimerAndRestPause() {
        let model=WorkoutViewModel(mission:TrainingPlan.missions[0])
        let start=Date(timeIntervalSince1970:1000)
        model.start(now:start)
        model.log(skipped:false,now:start.addingTimeInterval(10))
        model.pause(now:start.addingTimeInterval(20))
        XCTAssertEqual(model.seconds(now:start.addingTimeInterval(100)),20)
        XCTAssertEqual(model.restSeconds(now:start.addingTimeInterval(100)),50)
        model.resume(now:start.addingTimeInterval(100))
        XCTAssertEqual(model.restSeconds(now:start.addingTimeInterval(110)),40)
        XCTAssertEqual(model.seconds(now:start.addingTimeInterval(110)),30)
    }
    func testMetricValidationAndExport() {
        XCTAssertFalse(Metric.fat.valid(101))
        XCTAssertFalse(Metric.pain.valid(-1))
        XCTAssertTrue(Metric.weight.valid(150))
        XCTAssertEqual(Metric.weight.factor(true),0.45359237,accuracy:0.00001)
        XCTAssertEqual(ExportService.escape("=1+1"),"\"'=1+1\"")
        XCTAssertEqual(ExportService.escape("a,b"),"\"a,b\"")
    }
    func testBackupRoundTrip() throws {
        let profile=Profile();profile.restrictions=["push"]
        let m=Measurement();m.weight=180
        let data=try BackupPayload(profile:profile,measurements:[m],workouts:[]).encoded()
        let restored=try BackupPayload.decode(data)
        XCTAssertEqual(restored.measurements.first?.values["Weight"],180)
        XCTAssertEqual(restored.profile.restrictions,["push"])
        XCTAssertThrowsError(try BackupPayload.decode(Data("invalid".utf8)))
    }
    @MainActor func testPersistentRoundTrip() throws {
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        defer { try? FileManager.default.removeItem(at:directory) }
        let schema=Schema([Profile.self,WorkoutRecord.self,Measurement.self])
        let config=ModelConfiguration(schema:schema,url:directory.appendingPathComponent("test.store"))
        do {
            let container=try ModelContainer(for:schema,configurations:[config])
            let context=container.mainContext
            let p=Profile(); p.restrictions=["push"]; context.insert(p)
            let m=Measurement(); m.weight=180; context.insert(m)
            context.insert(WorkoutRecord(day:1,status:"Completed",minutes:12,painBefore:0,painAfter:0,notes:"test",details:"exercise"))
            try context.save()
        }
        let reopened=try ModelContainer(for:schema,configurations:[config])
        XCTAssertEqual(try reopened.mainContext.fetch(FetchDescriptor<Mission53.Measurement>()).first?.weight,180)
        XCTAssertEqual(try reopened.mainContext.fetch(FetchDescriptor<WorkoutRecord>()).first?.day,1)
        XCTAssertEqual(try reopened.mainContext.fetch(FetchDescriptor<Profile>()).first?.restrictions,["push"])
    }
}
