import SwiftUI
import SwiftData
import Charts

enum Metric: String, CaseIterable, Identifiable {
    case weight = "Weight", fat = "Body fat", waist = "Waist", chest = "Chest", arm = "Arm", thigh = "Thigh", pulse = "Resting heart rate", systolic = "Systolic BP", diastolic = "Diastolic BP", sleep = "Sleep", walking = "Walking time", distance = "Walking distance", pain = "Pain", energy = "Energy"
    var id: String { rawValue }
    var key: ReferenceWritableKeyPath<Measurement, Double?> {
        switch self {
        case .weight: return \.weight
        case .fat: return \.bodyFat
        case .waist: return \.waist
        case .chest: return \.chest
        case .arm: return \.arm
        case .thigh: return \.thigh
        case .pulse: return \.pulse
        case .systolic: return \.systolic
        case .diastolic: return \.diastolic
        case .sleep: return \.sleep
        case .walking: return \.walkingMinutes
        case .distance: return \.walkingDistance
        case .pain: return \.pain
        case .energy: return \.energy
        }
    }
    func factor(_ metric: Bool) -> Double {
        guard metric else { return 1 }
        switch self { case .weight: return 0.45359237; case .waist, .chest, .arm, .thigh: return 2.54; case .distance: return 1.609344; default: return 1 }
    }
    func unit(_ metric: Bool) -> String {
        switch self {
        case .weight: return metric ? "kg" : "lb"
        case .waist,.chest,.arm,.thigh: return metric ? "cm" : "in"
        case .fat: return "%"
        case .pulse: return "bpm"
        case .systolic,.diastolic: return "mmHg"
        case .sleep: return "hours"
        case .walking: return "min"
        case .distance: return metric ? "km" : "mi"
        case .pain,.energy: return "/10"
        }
    }
    func valid(_ v: Double) -> Bool {
        guard v.isFinite, v >= 0 else { return false }
        switch self {
        case .fat: return v <= 100
        case .pain,.energy: return v <= 10
        case .sleep: return v <= 24
        case .walking: return v <= 1440
        case .distance: return true
        default: return v > 0
        }
    }
}
struct ProgressViewScreen: View {
    let profile: Profile
    @Query(sort: \Measurement.date, order: .reverse) private var log: [Measurement]
    @Query(sort: \WorkoutRecord.date, order: .reverse) private var workouts: [WorkoutRecord]
    @State private var metric: Metric = .weight
    @State private var range = 28
    @State private var add = false
    @State private var showWorkouts = false
    private var since: Date { range == 0 ? .distantPast : Calendar.current.date(byAdding: .day, value: -(range-1), to: Calendar.current.startOfDay(for: .now)) ?? .distantPast }
    var chartLog: [Measurement] { log.filter { $0.date >= since && $0[keyPath: metric.key] != nil }.reversed() }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                Button { add = true } label: { Label("Log measurements", systemImage: "plus.circle.fill") }.buttonStyle(MissionButton())
                Picker("Period", selection: $range) { Text("7 days").tag(7); Text("28 days").tag(28); Text("90 days").tag(90); Text("All").tag(0) }.pickerStyle(.segmented)
                Panel {
                    Text("Training activity").font(.headline)
                    let visible = workouts.filter { $0.date >= since }
                    HStack { Text("\(visible.filter { $0.status == "Completed" }.count) completed"); Spacer(); Text(String(format: "%.0f min", visible.reduce(0) { $0 + $1.minutes })) }
                    if !visible.isEmpty {
                        Chart(visible) { item in
                            BarMark(x: .value("Day", item.day), y: .value("Minutes", item.minutes)).foregroundStyle(Theme.olive)
                        }.frame(height: 130).accessibilityLabel("Training minutes by mission day")
                    }
                    Text("Recovery and adapted rest are valid records.").font(.caption).foregroundStyle(Theme.muted)
                    Button("Review session history") { showWorkouts = true }
                }
                Panel {
                    Picker("Measurement", selection: $metric) { ForEach(Metric.allCases) { Text($0.rawValue).tag($0) } }
                    if chartLog.isEmpty {
                        ContentUnavailableView("No measurements yet", systemImage: "chart.xyaxis.line", description: Text("Add a measurement to start tracking."))
                    } else {
                        let last: Double = chartLog.last?[keyPath: metric.key] ?? 0
                        Text(String(format: "%.1f %@", last * metric.factor(profile.metric), metric.unit(profile.metric))).font(.largeTitle.bold()).foregroundStyle(Theme.lime)
                        if chartLog.count > 1, let first = chartLog.first?[keyPath: metric.key] {
                            Text(String(format: "%+.1f %@ in period", (last-first)*metric.factor(profile.metric), metric.unit(profile.metric))).foregroundStyle(Theme.muted)
                        }
                        Chart(chartLog) { m in
                            let y = (m[keyPath: metric.key] ?? 0) * metric.factor(profile.metric)
                            LineMark(x: .value("Date",m.date), y: .value(metric.rawValue,y)).foregroundStyle(Theme.lime)
                            PointMark(x: .value("Date",m.date), y: .value(metric.rawValue,y)).foregroundStyle(Theme.lime)
                        }.frame(height: 210).accessibilityLabel("\(metric.rawValue) trend")
                    }
                }
                if let weight = log.first(where: { $0.weight != nil })?.weight, profile.heightInches > 0 {
                    Panel {
                        Text("BMI (estimate)").font(.headline)
                        Text(String(format:"%.1f",703*weight/pow(profile.heightInches,2))).font(.title.bold())
                        Text("BMI is a screening estimate, not a diagnosis.").font(.caption)
                    }
                }
                if let m = log.first(where: { $0.weight != nil && $0.bodyFat != nil }), let w = m.weight, let f = m.bodyFat {
                    Panel {
                        Text("Estimated lean mass").font(.headline)
                        Text(String(format:"%.1f %@",w*(1-f/100)*Metric.weight.factor(profile.metric),Metric.weight.unit(profile.metric))).font(.title.bold())
                        Text("Based on same-entry weight and body fat.").font(.caption)
                    }
                }
                Panel {
                    Text("Measurement history").font(.headline)
                    ForEach(log) { item in
                        NavigationLink {
                            MeasurementDetail(item: item, metricUnits: profile.metric)
                        } label: {
                            HStack {
                                Text(item.date.formatted(date: .abbreviated, time: .omitted))
                                Spacer()
                                if let w = item.weight { Text(String(format:"%.1f %@", w*Metric.weight.factor(profile.metric),Metric.weight.unit(profile.metric))) }
                                Image(systemName: "chevron.right").font(.caption)
                            }
                        }
                        Divider()
                    }
                    if log.isEmpty { Text("Nothing recorded.").foregroundStyle(Theme.muted) }
                }
            }.padding()
        }.background(Theme.charcoal).navigationTitle("Progress")
        .sheet(isPresented: $add) { NavigationStack { MeasurementForm(metricUnits: profile.metric) } }
        .sheet(isPresented: $showWorkouts) {
            NavigationStack {
                List(workouts) { w in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Day \(w.day) • \(w.status)").font(.headline)
                        Text(w.date.formatted(date: .abbreviated, time: .shortened))
                        Text("Pain \(w.painBefore) → \(w.painAfter) • \(Int(w.minutes)) min").font(.caption)
                        Text(w.details).font(.callout); Text(w.notes).font(.caption)
                    }
                }.navigationTitle("Session history").toolbar { ToolbarItem(placement:.cancellationAction) { Button("Done") { showWorkouts = false } } }
            }
        }
    }
}
struct MeasurementForm: View {
    let metricUnits: Bool
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var values: [Metric:String] = [:]
    @State private var notes = ""
    @State private var date = Date()
    @State private var error = ""
    var body: some View {
        Form {
            DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
            Section("Optional measurements") {
                ForEach(Metric.allCases) { field in
                    TextField("\(field.rawValue) (\(field.unit(metricUnits)))", text: Binding(get: { values[field, default:""] }, set: { values[field] = $0 })).keyboardType(.decimalPad)
                }
            }
            Section("Notes") { TextField("How are you feeling?", text: $notes, axis: .vertical) }
            if !error.isEmpty { Text(error).foregroundStyle(.red) }
            Button("Save entry") { save() }.buttonStyle(MissionButton())
        }.navigationTitle("New entry").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
    }
    func save() {
        let m = Measurement(date: date)
        for field in Metric.allCases {
            let raw = values[field,default:""].trimmingCharacters(in: .whitespacesAndNewlines)
            if raw.isEmpty { continue }
            guard let input = Double(raw.replacingOccurrences(of:",", with:".")), field.valid(input/field.factor(metricUnits)) else {
                error = "Check \(field.rawValue). Enter a valid nonnegative measurement."; return
            }
            m[keyPath:field.key] = input / field.factor(metricUnits)
        }
        guard values.values.contains(where:{ !$0.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }) || !notes.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { error = "Enter at least one measurement or note."; return }
        if let s = m.systolic, let d = m.diastolic, s <= d { error = "Check blood pressure values: systolic should exceed diastolic."; return }
        m.notes = notes; context.insert(m)
        do { try context.save(); dismiss() } catch { context.rollback(); self.error = error.localizedDescription }
    }
}
struct MeasurementDetail: View {
    let item: Measurement
    let metricUnits: Bool
    var body: some View {
        List {
            ForEach(Metric.allCases) { m in
                if let v = item[keyPath:m.key] {
                    LabeledContent(m.rawValue, value:String(format:"%.1f %@",v*m.factor(metricUnits),m.unit(metricUnits)))
                }
            }
            if !item.notes.isEmpty { Text(item.notes) }
        }.navigationTitle(item.date.formatted(date:.abbreviated,time:.omitted))
    }
}
