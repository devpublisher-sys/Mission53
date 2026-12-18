import SwiftUI
import SwiftData

struct WorkoutView: View {
    let mission: Mission
    let profile: Profile
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var records: [WorkoutRecord]
    @State private var vm: WorkoutViewModel
    @State private var error = ""
    @State private var replacing = false
    @State private var confirmExit = false
    @State private var showSavedRecord = true
    init(mission: Mission, profile: Profile) {
        self.mission = mission; self.profile = profile
        _vm = State(initialValue: WorkoutViewModel(mission: mission, restrictions: profile.restrictions))
    }
    var existing: WorkoutRecord? { records.first { $0.day == mission.day } }
    var body: some View {
        @Bindable var model = vm
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                Panel {
                    Text("DAY \(mission.day) • \(mission.phase.uppercased())").font(.caption.bold()).foregroundStyle(Theme.lime)
                    Text(mission.title).font(.title.bold())
                    Text(mission.focus).foregroundStyle(Theme.muted)
                }
                if let existing, showSavedRecord {
                    Panel {
                        Text(existing.status).font(.title2.bold())
                        Text(existing.date.formatted(date: .abbreviated, time: .shortened))
                        Text(existing.details.isEmpty ? "No exercise details recorded." : existing.details).font(.callout)
                        Text(existing.notes)
                        Button("Replace this day's log") { confirmExit = true }.buttonStyle(.bordered)
                    }
                } else if !profile.cleared && !mission.exercises.isEmpty {
                    SafetyCard()
                    Text("A clinician clearance acknowledgment is required before starting a training session.")
                    NavigationLink("Review profile") { SettingsView(profile: profile) }
                    Button("Record rest instead") { save("Adapted rest") }
                } else if vm.startedAt == nil {
                    Panel {
                        Text("Before your session").font(.headline)
                        Stepper("Pain: \(vm.prePain)/10", value: $model.prePain, in: 0...10)
                        if mission.week > 1 && !mission.recovery {
                            Toggle("I tolerated the prior dose and have clearance to increase", isOn: $model.readyToProgress)
                        }
                        Text("Start with one set and the week-one amount. More is optional, never required.")
                        if !mission.recovery { Text("Warm up with 5–10 minutes of easy movement. Cool down gradually afterward.").font(.callout) }
                        Button(mission.recovery ? "Begin recovery log" : "Begin session") {
                            vm.start()
                            if vm.readyToProgress, let e = vm.current { vm.actual = e.amounts[mission.week - 1] }
                        }.buttonStyle(MissionButton())
                        if mission.recovery {
                            Button("Log a rest day") { save("Recovery") }
                        }
                    }
                    SafetyCard()
                } else {
                    TimelineView(.periodic(from: .now, by: 1)) { timeline in
                        Panel {
                            HStack {
                                Label(String(format:"%02d:%02d",vm.seconds(now:timeline.date)/60,vm.seconds(now:timeline.date)%60), systemImage:"clock").font(.title2.monospacedDigit())
                                Spacer()
                                Button(vm.activeSince == nil ? "Resume" : "Pause") { vm.activeSince == nil ? vm.resume() : vm.pause() }.buttonStyle(.bordered)
                            }
                            if vm.restSeconds(now: timeline.date) > 0 {
                                Text("Rest • \(vm.restSeconds(now: timeline.date)) sec").font(.headline).foregroundStyle(Theme.lime)
                                Button("End rest early") { vm.skipRest() }.disabled(vm.activeSince == nil)
                            }
                        }
                    }
                    if let exercise = vm.current {
                        Panel {
                            Text("EXERCISE \(vm.index+1) OF \(vm.exercises.count)").font(.caption.bold()).foregroundStyle(Theme.lime)
                            ProgressView(value: Double(vm.index), total: Double(max(1,vm.exercises.count)))
                            Label(exercise.name, systemImage: exercise.symbol).font(.title2.bold())
                            Text(exercise.instruction)
                            Text(exercise.caution).font(.caption).foregroundStyle(Theme.muted)
                            Text("Optional target: " + exercise.dose(week: vm.readyToProgress ? mission.week : 1)).font(.subheadline.weight(.semibold))
                            Stepper("Actual \(exercise.seconds ? "seconds" : "reps")\(exercise.perSide ? " / side" : ""): \(vm.actual)", value: $model.actual, in: 0...3600, step: exercise.id == "walk" ? 60 : exercise.seconds ? 5 : 1)
                            Stepper("Actual sets: \(vm.actualSets)", value: $model.actualSets, in: 1...TrainingPlan.options(for: mission, clearedProgression: vm.readyToProgress))
                            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                                Button("Log exercise") {
                                    guard vm.restSeconds() == 0 else { return }
                                    vm.log(skipped: false)
                                    if vm.readyToProgress, let next = vm.current { vm.actual = next.amounts[mission.week - 1] }
                                }.buttonStyle(MissionButton()).disabled(vm.activeSince == nil || vm.restSeconds(now:timeline.date) > 0)
                            }
                            HStack {
                                Button("Skip") { vm.log(skipped: true) }.disabled(vm.activeSince == nil)
                                Spacer()
                                Button("Substitute") { replacing = true }.disabled(vm.activeSince == nil)
                            }
                        }
                    }
                    Panel {
                        Text(vm.finished ? "Session review" : "Session notes & stop").font(.headline)
                        if vm.finished { Text("Cool down with easy movement. Record how you felt; rest is always allowed.") }
                        Stepper("Pain afterward: \(vm.postPain)/10", value: $model.postPain, in: 0...10)
                        TextField("Notes, symptoms or energy", text: $model.notes, axis: .vertical).textFieldStyle(.roundedBorder)
                        Button(vm.finished ? "Save session" : "Save partial & stop") { save(vm.finished ? (mission.recovery ? "Recovery" : (vm.results.contains { !$0.hasSuffix(": skipped") } ? "Completed" : "Adapted rest")) : "Partial") }.buttonStyle(MissionButton())
                        Button("Record medically necessary rest") { save("Adapted rest") }
                    }
                    SafetyCard()
                }
                if !error.isEmpty { Text(error).foregroundStyle(.red) }
            }.padding()
        }.background(Theme.charcoal).navigationTitle("Today's mission").navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(vm.startedAt != nil)
        .confirmationDialog("Replace the existing day log only when you save a new session?", isPresented: $confirmExit, titleVisibility: .visible) {
            Button("Start replacement") { showSavedRecord = false }
        }
        .sheet(isPresented: $replacing) {
            NavigationStack {
                List(TrainingPlan.library.filter { !vm.restricted.contains($0.id) && $0.id != "counter" }) { e in
                    Button(e.name) { vm.substitute(e); replacing = false }
                }.navigationTitle("Choose alternative").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { replacing = false } } }
            }
        }
    }
    func save(_ status: String) {
        let details = vm.results.joined(separator: "\n")
        if let existing {
            existing.date = .now; existing.status = status; existing.minutes = Double(vm.seconds())/60
            existing.painBefore = vm.prePain; existing.painAfter = vm.postPain; existing.notes = vm.notes; existing.details = details
        } else {
            context.insert(WorkoutRecord(day: mission.day, status: status, minutes: Double(vm.seconds())/60, painBefore: vm.prePain, painAfter: vm.postPain, notes: vm.notes, details: details))
        }
        do { try context.save(); dismiss() } catch { context.rollback(); self.error = error.localizedDescription }
    }
}
