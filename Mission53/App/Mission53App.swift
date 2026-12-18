import SwiftUI
import SwiftData

@main struct Mission53App: App {
    private let container: ModelContainer?
    private let failure: String?
    init() {
        do {
            container = try ModelContainer(for: Profile.self, WorkoutRecord.self, Measurement.self)
            failure = nil
        } catch {
            container = nil
            failure = error.localizedDescription
        }
    }
    var body: some Scene {
        WindowGroup {
            if let container {
                RootView().modelContainer(container)
                    .preferredColorScheme(.dark).tint(Theme.lime)
            } else {
                ContentUnavailableView("Unable to open local data", systemImage: "externaldrive.badge.exclamationmark", description: Text(failure ?? "Unknown error. Your data has not been reset."))
            }
        }
    }
}
struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [Profile]
    @State private var error = ""
    var body: some View {
        Group {
            if let profile = profiles.first {
                TabView {
                    NavigationStack { DashboardView(profile: profile) }.tabItem { Label("Mission", systemImage: "shield") }
                    NavigationStack { CalendarView(profile: profile) }.tabItem { Label("Calendar", systemImage: "calendar") }
                    NavigationStack { LibraryView() }.tabItem { Label("Exercises", systemImage: "figure.strengthtraining.traditional") }
                    NavigationStack { ProgressViewScreen(profile: profile) }.tabItem { Label("Progress", systemImage: "chart.xyaxis.line") }
                    NavigationStack { SettingsView(profile: profile) }.tabItem { Label("Profile", systemImage: "person.crop.circle") }
                }
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "shield.lefthalf.filled").font(.system(size: 70)).foregroundStyle(Theme.lime)
                    Text("MISSION 53").font(.largeTitle.bold())
                    Text("Strength. Discipline. Longevity.").foregroundStyle(Theme.muted)
                    Text("Your personal 28-day conditioning log. No account required.").multilineTextAlignment(.center)
                    Button("Set up my mission") {
                        context.insert(Profile())
                        do { try context.save() } catch { context.rollback(); self.error = error.localizedDescription }
                    }.buttonStyle(MissionButton())
                    if !error.isEmpty { Text(error).foregroundStyle(.red) }
                }.padding(30).frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.charcoal)
            }
        }
    }
}
