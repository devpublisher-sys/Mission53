import Foundation
import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct BackupFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
struct BackupPayload: Codable {
    let version: Int
    let profile: ProfileData
    let measurements: [MeasurementData]
    let workouts: [WorkoutData]
    struct ProfileData: Codable {
        let age: Int
        let heightInches, targetWeight: Double
        let preferredMinutes: Int
        let limitations, experience: String
        let restrictions: [String]
        let metric: Bool
        let started: Date
        init(_ p: Profile) {
            age=p.age; heightInches=p.heightInches; targetWeight=p.targetWeight; preferredMinutes=p.preferredMinutes
            limitations=p.limitations; experience=p.experience; restrictions=p.restrictions; metric=p.metric; started=p.started
        }
        func apply(to p: Profile) {
            p.age=age; p.heightInches=heightInches; p.targetWeight=targetWeight; p.preferredMinutes=preferredMinutes
            p.limitations=limitations; p.experience=experience; p.restrictions=restrictions; p.metric=metric; p.started=started
            p.cleared=false // require a fresh review after importing
        }
    }
    struct MeasurementData: Codable {
        let id: UUID
        let date: Date
        let values: [String:Double]
        let notes: String
        init(_ m: Measurement) {
            id=m.id; date=m.date; notes=m.notes
            values=Dictionary(uniqueKeysWithValues:Metric.allCases.compactMap { field in m[keyPath:field.key].map { (field.rawValue,$0) } })
        }
        func model() -> Measurement {
            let m=Measurement(date:date); m.id=id; m.notes=notes
            for field in Metric.allCases { m[keyPath:field.key]=values[field.rawValue] }
            return m
        }
    }
    struct WorkoutData: Codable {
        let day: Int
        let date: Date
        let status: String
        let minutes: Double
        let painBefore, painAfter: Int
        let notes, details: String
        init(_ w:WorkoutRecord) {
            day=w.day; date=w.date; status=w.status; minutes=w.minutes; painBefore=w.painBefore; painAfter=w.painAfter; notes=w.notes; details=w.details
        }
        func model() -> WorkoutRecord { WorkoutRecord(day:day,date:date,status:status,minutes:minutes,painBefore:painBefore,painAfter:painAfter,notes:notes,details:details) }
    }
    init(profile:Profile,measurements:[Measurement],workouts:[WorkoutRecord]) {
        version=1; self.profile=ProfileData(profile); self.measurements=measurements.map(MeasurementData.init);self.workouts=workouts.map(WorkoutData.init)
    }
    func validate() throws {
        guard version==1, (18...120).contains(profile.age), profile.heightInches.isFinite, profile.heightInches>=0,
              profile.targetWeight.isFinite, profile.targetWeight>=0, (5...60).contains(profile.preferredMinutes),
              profile.restrictions.allSatisfy({TrainingPlan.exercise($0) != nil}),
              Set(workouts.map(\.day)).count==workouts.count, Set(measurements.map(\.id)).count==measurements.count,
              workouts.allSatisfy({ (1...28).contains($0.day) && ["Completed","Partial","Recovery","Adapted rest"].contains($0.status) && $0.minutes.isFinite && $0.minutes>=0 && (0...10).contains($0.painBefore) && (0...10).contains($0.painAfter) }),
              measurements.allSatisfy({ m in m.values.allSatisfy { pair in Metric(rawValue:pair.key)?.valid(pair.value) == true } })
        else { throw BackupError.invalid }
    }
    func encoded() throws -> Data {
        try validate()
        let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys];encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }
    static func decode(_ data:Data) throws -> BackupPayload {
        guard data.count <= 10_000_000 else { throw BackupError.invalid }
        let decoder=JSONDecoder();decoder.dateDecodingStrategy = .iso8601
        let payload=try decoder.decode(Self.self,from:data);try payload.validate();return payload
    }
    @MainActor func restore(profile existing:Profile, context:ModelContext, measurements oldMeasurements:[Measurement], workouts oldWorkouts:[WorkoutRecord]) throws {
        try validate()
        // Update matching uniquely identified records instead of deleting/reinserting them.
        let incomingM=Set(measurements.map(\.id))
        for old in oldMeasurements where !incomingM.contains(old.id) { context.delete(old) }
        for data in measurements {
            if let old=oldMeasurements.first(where:{$0.id==data.id}) {
                old.date=data.date;old.notes=data.notes
                for field in Metric.allCases { old[keyPath:field.key]=data.values[field.rawValue] }
            } else { context.insert(data.model()) }
        }
        let incomingW=Set(workouts.map(\.day))
        for old in oldWorkouts where !incomingW.contains(old.day) { context.delete(old) }
        for data in workouts {
            if let old=oldWorkouts.first(where:{$0.day==data.day}) {
                old.date=data.date;old.status=data.status;old.minutes=data.minutes;old.painBefore=data.painBefore;old.painAfter=data.painAfter;old.notes=data.notes;old.details=data.details
            } else { context.insert(data.model()) }
        }
        profile.apply(to:existing)
        do { try context.save() } catch {context.rollback();throw error}
    }
}
enum BackupError: LocalizedError {
    case invalid
    var errorDescription:String? { "Backup is incompatible, too large, or contains invalid data." }
}
