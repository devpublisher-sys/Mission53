import Foundation
import SwiftData

@Model final class Profile {
    var age: Int = 53
    var heightInches: Double = 0
    var targetWeight: Double = 0
    var preferredMinutes: Int = 20
    var limitations: String = ""
    var restrictions: [String] = []
    var cleared: Bool = false
    var metric: Bool = false
    var experience: String = "Beginner"
    var started: Date = Date()
    init() {}
}

@Model final class WorkoutRecord {
    @Attribute(.unique) var day: Int
    var date: Date
    var status: String
    var minutes: Double
    var painBefore: Int
    var painAfter: Int
    var notes: String
    var details: String
    init(day: Int, date: Date = .now, status: String, minutes: Double, painBefore: Int, painAfter: Int, notes: String, details: String) {
        self.day = day; self.date = date; self.status = status; self.minutes = minutes
        self.painBefore = painBefore; self.painAfter = painAfter; self.notes = notes; self.details = details
    }
}

@Model final class Measurement {
    @Attribute(.unique) var id: UUID = UUID()
    var date: Date = Date()
    var weight: Double?
    var bodyFat: Double?
    var waist: Double?
    var chest: Double?
    var arm: Double?
    var thigh: Double?
    var pulse: Double?
    var systolic: Double?
    var diastolic: Double?
    var sleep: Double?
    var walkingMinutes: Double?
    var walkingDistance: Double?
    var pain: Double?
    var energy: Double?
    var notes: String = ""
    init(date: Date = .now) { self.date = date }
}
