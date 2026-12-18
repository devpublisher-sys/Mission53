import SwiftUI
import SwiftData
import UserNotifications
import UniformTypeIdentifiers

struct SettingsView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @Query private var measurements: [Measurement]
    @Query private var workouts: [WorkoutRecord]
    @State private var status = ""
    @State private var export = false
    @State private var file = ExportFile(text:"")
    @State private var filename = "Mission53-measurements"
    @State private var deleteConfirm = false
    @State private var reminderTime = Date()
    @State private var restrictionsOpen = false
    @State private var backup = BackupFile()
    @State private var exportingBackup = false
    @State private var importingBackup = false
    @State private var pendingBackup: BackupPayload?
    @State private var restoreConfirm = false
    var body: some View {
        Form {
            Section("Personal profile") {
                Stepper("Age: \(profile.age)", value: $profile.age, in: 18...120)
                Toggle("Metric units", isOn: $profile.metric)
                TextField(profile.metric ? "Height (cm)" : "Height (in)", value: Binding(get:{profile.heightInches*(profile.metric ? 2.54 : 1)}, set:{if $0.isFinite && $0 >= 0 { profile.heightInches = $0/(profile.metric ? 2.54 : 1) }}), format:.number).keyboardType(.decimalPad)
                TextField(profile.metric ? "Target weight (kg), optional" : "Target weight (lb), optional", value: Binding(get:{profile.targetWeight*Metric.weight.factor(profile.metric)},set:{if $0.isFinite && $0 >= 0 { profile.targetWeight = $0/Metric.weight.factor(profile.metric) }}), format:.number).keyboardType(.decimalPad)
                Picker("Experience", selection: $profile.experience) { ForEach(["Beginner","Returning","Experienced"],id:\.self) { Text($0) } }
                Stepper("Preferred minutes: \(profile.preferredMinutes)",value:$profile.preferredMinutes,in:5...60,step:5)
                Text("Time preference is for planning, not a required session length.").font(.caption)
            }
            Section("Training readiness") {
                Toggle("My clinician has cleared me for this activity", isOn:$profile.cleared)
                Text("This acknowledgment is not medical clearance itself. Follow the restrictions provided by your clinician.").font(.caption)
                TextField("Physical limitations (optional, stored locally)",text:$profile.limitations,axis:.vertical)
                DisclosureGroup("Exclude exercises (\(profile.restrictions.count))",isExpanded:$restrictionsOpen) {
                    ForEach(TrainingPlan.library) { e in
                        Toggle(e.name,isOn:Binding(get:{profile.restrictions.contains(e.id)},set:{value in
                            var ids=Set(profile.restrictions); if value { ids.insert(e.id) } else { ids.remove(e.id) }; profile.restrictions=ids.sorted()
                        }))
                    }
                }
            }
            Section("Daily reminder") {
                DatePicker("Time",selection:$reminderTime,displayedComponents:.hourAndMinute)
                Button("Set daily reminder") {
                    let components=Calendar.current.dateComponents([.hour,.minute],from:reminderTime)
                    Task {
                        do {
                            let center = UNUserNotificationCenter.current()
                            guard try await center.requestAuthorization(options:[.alert,.sound]) else { status="Notification permission not granted."; return }
                            let content=UNMutableNotificationContent(); content.title="Mission 53"; content.body="Review your mission or recovery plan today."
                            try await center.add(UNNotificationRequest(identifier:"mission53.daily",content:content,trigger:UNCalendarNotificationTrigger(dateMatching:components,repeats:true)))
                            status="Daily reminder scheduled."
                        } catch { status=error.localizedDescription }
                    }
                }
                Button("Disable reminder") { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:["mission53.daily"]); status="Reminder removed." }
            }
            Section("Local data") {
                Button("Export measurements CSV") { file=ExportFile(text:ExportService.measurements(measurements));filename="Mission53-measurements";export=true }
                Button("Export workout CSV") { file=ExportFile(text:ExportService.workouts(workouts));filename="Mission53-workouts";export=true }
                Button("Create full JSON backup") {
                    do {
                        backup = BackupFile(data: try BackupPayload(profile:profile,measurements:measurements,workouts:workouts).encoded())
                        exportingBackup=true
                    } catch { status=error.localizedDescription }
                }
                Button("Restore JSON backup") { importingBackup=true }
                Text("Backup and restore includes profile and logs. Restoring replaces this device’s records and resets training clearance.").font(.caption)
                Text("Exports contain personal information. Save only to a location you trust. HealthKit is not connected. No account or network is required.").font(.caption)
                Button("Delete all workout and measurement logs",role:.destructive) { deleteConfirm=true }
            }
            Section("Save") {
                Button("Save profile") {
                    guard profile.heightInches.isFinite, profile.heightInches >= 0, profile.targetWeight.isFinite, profile.targetWeight >= 0 else { status="Height and target weight must be nonnegative."; return }
                    do { try context.save();status="Profile saved." } catch { context.rollback();status=error.localizedDescription }
                }.buttonStyle(MissionButton())
                if !status.isEmpty { Text(status).font(.callout) }
            }
        }.navigationTitle("Profile & settings")
        .fileExporter(isPresented:$export,document:file,contentType:.commaSeparatedText,defaultFilename:filename) { result in
            switch result { case .success: status="CSV exported."; case .failure(let error):status=error.localizedDescription }
        }
        .fileExporter(isPresented:$exportingBackup,document:backup,contentType:.json,defaultFilename:"Mission53-backup") { result in
            switch result { case .success: status="Backup exported.";case .failure(let error):status=error.localizedDescription }
        }
        .fileImporter(isPresented:$importingBackup,allowedContentTypes:[.json]) { result in
            do {
                let url=try result.get()
                let access=url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let size=try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
                guard size <= 10_000_000 else { throw BackupError.invalid }
                pendingBackup=try BackupPayload.decode(Data(contentsOf:url))
                restoreConfirm=true
            } catch { status=error.localizedDescription }
        }
        .alert("Replace current profile and logs?",isPresented:$restoreConfirm) {
            Button("Restore backup",role:.destructive) {
                do {
                    try pendingBackup?.restore(profile:profile,context:context,measurements:measurements,workouts:workouts)
                    status="Backup restored. Review clearance before training."
                } catch { status=error.localizedDescription }
                pendingBackup=nil
            }
            Button("Cancel",role:.cancel) { pendingBackup=nil }
        } message: { Text("Export your current records first if you want to keep them. This replaces existing measurements and workouts.") }
        .confirmationDialog("Permanently remove training and measurement history?",isPresented:$deleteConfirm,titleVisibility:.visible) {
            Button("Delete history",role:.destructive) {
                workouts.forEach { context.delete($0) }; measurements.forEach { context.delete($0) }
                do { try context.save();status="History deleted." } catch { context.rollback();status=error.localizedDescription }
            }
        }
    }
}
