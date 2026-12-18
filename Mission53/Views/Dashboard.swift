import SwiftUI
import SwiftData

struct DashboardView: View {
    let profile: Profile
    @Query(sort: \WorkoutRecord.day) private var records: [WorkoutRecord]
    @Query(sort: \Measurement.date, order: .reverse) private var measurements: [Measurement]
    private var resolved: Set<Int> { Set(records.filter { $0.status != "Partial" }.map(\.day)) }
    private var next: Mission? { TrainingPlan.nextDay(completed: resolved).flatMap { day in TrainingPlan.missions.first { $0.day == day } } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "shield.lefthalf.filled").font(.system(size: 44)).foregroundStyle(Theme.lime)
                    VStack(alignment: .leading) {
                        Text("MISSION 53").font(.system(.largeTitle, design: .monospaced).bold())
                        Text("Strength. Discipline. Longevity.").font(.caption).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                }
                Panel {
                    Text("28-DAY CONDITIONING").font(.caption.weight(.semibold)).foregroundStyle(Theme.lime)
                    HStack(alignment: .firstTextBaseline) {
                        Text(next.map { "Day \($0.day)" } ?? "Mission reviewed").font(.largeTitle.bold())
                        Spacer()
                        Text("\(resolved.count) / 28 logged").foregroundStyle(Theme.muted)
                    }
                    ProgressView(value: Double(resolved.count), total: 28).tint(Theme.lime)
                    if let next {
                        Text("PHASE \(next.week)  •  \(next.phase.uppercased())").font(.caption.bold()).foregroundStyle(Theme.lime)
                        Text(next.title).font(.title2.bold())
                        Text(next.focus).foregroundStyle(Theme.muted)
                        if profile.cleared || next.exercises.isEmpty {
                            NavigationLink { WorkoutView(mission: next, profile: profile) } label: { Label("Open today's mission", systemImage: "play.fill") }.buttonStyle(MissionButton())
                        } else {
                            Text("Review clearance and exercise restrictions in Profile first.").font(.callout)
                            NavigationLink("Review profile") { SettingsView(profile: profile) }
                            NavigationLink("Open mission to log rest") { WorkoutView(mission:next,profile:profile) }
                        }
                    } else { Text("Review your progress and recovery before planning a next cycle.") }
                }
                HStack(spacing: 10) {
                    metric("Completed", "\(records.filter { $0.status == "Completed" }.count)", "checkmark.circle")
                    metric("Weight", measurements.first(where: { $0.weight != nil })?.weight.map { String(format: "%.1f", profile.metric ? $0 * 0.45359237 : $0) + (profile.metric ? " kg" : " lb") } ?? "—", "scalemass")
                    metric("Body fat", measurements.first(where: { $0.bodyFat != nil })?.bodyFat.map { String(format: "%.1f%%", $0) } ?? "—", "chart.pie")
                }
                SafetyCard()
                Panel {
                    Text("90-day roadmap").font(.headline)
                    Text("Days 1–28: foundation • Days 29–56: review and build • Days 57–84: endurance • Days 85–90: recovery. Later sessions require a new reviewed plan; no automatic escalation.").font(.callout).foregroundStyle(Theme.muted)
                }
            }.padding()
        }.background(Theme.charcoal).navigationTitle("Command Center").navigationBarTitleDisplayMode(.inline)
    }
    func metric(_ title: String, _ value: String, _ icon: String) -> some View {
        Panel { Image(systemName: icon).foregroundStyle(Theme.lime); Text(value).font(.headline).minimumScaleFactor(0.7); Text(title).font(.caption).foregroundStyle(Theme.muted) }
            .accessibilityElement(children: .combine)
    }
}
struct CalendarView: View {
    let profile: Profile
    @Query private var records: [WorkoutRecord]
    var body: some View {
        List {
            ForEach(1...4, id: \.self) { week in
                Section("Phase \(week) — \(TrainingPlan.missions[(week-1)*7].phase)") {
                    ForEach(TrainingPlan.missions.filter { $0.week == week }) { mission in
                        NavigationLink {
                            WorkoutView(mission: mission, profile: profile)
                        } label: {
                            HStack {
                                Text(String(format:"%02d",mission.day)).font(.system(.title2, design: .monospaced).bold()).foregroundStyle(Theme.lime)
                                VStack(alignment: .leading) {
                                    Text(mission.title).font(.headline)
                                    Text(records.first { $0.day == mission.day }?.status ?? "Not logged").font(.caption).foregroundStyle(Theme.muted)
                                }
                                Spacer()
                                if records.contains(where: { $0.day == mission.day && $0.status == "Completed" }) { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.lime) }
                            }
                        }
                    }
                }
            }
        }.scrollContentBackground(.hidden).background(Theme.charcoal).navigationTitle("Training calendar")
    }
}
struct LibraryView: View {
    @State private var search = ""
    var body: some View {
        List(TrainingPlan.library.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }) { exercise in
            NavigationLink { ExerciseDetail(exercise: exercise) } label: {
                Label { VStack(alignment: .leading) { Text(exercise.name); Text(exercise.muscles).font(.caption).foregroundStyle(Theme.muted) } } icon: { Image(systemName: exercise.symbol).foregroundStyle(Theme.lime) }
            }
        }.searchable(text: $search).scrollContentBackground(.hidden).background(Theme.charcoal).navigationTitle("Exercise library")
    }
}
struct ExerciseDetail: View {
    let exercise: Exercise
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Panel {
                    Image(systemName: exercise.symbol).font(.system(size: 64)).foregroundStyle(Theme.lime).frame(maxWidth: .infinity).accessibilityHidden(true)
                    Text(exercise.name).font(.title.bold())
                    Text(exercise.muscles).foregroundStyle(Theme.muted)
                    Text("Technique").font(.headline)
                    Text(exercise.instruction)
                }
                Panel { Text("Precautions").font(.headline); Text(exercise.caution); Text("Alternative").font(.headline); Text(exercise.alternative) }
                Panel {
                    Text("Optional weekly targets").font(.headline)
                    ForEach(1...4, id: \.self) { week in HStack { Text("Week \(week)"); Spacer(); Text(exercise.dose(week: week)).foregroundStyle(Theme.lime) } }
                    Text("Start with week-one amounts, and increase only after tolerating the previous dose and clinician approval.").font(.caption)
                }
            }.padding()
        }.background(Theme.charcoal).navigationTitle("Exercise details").navigationBarTitleDisplayMode(.inline)
    }
}
