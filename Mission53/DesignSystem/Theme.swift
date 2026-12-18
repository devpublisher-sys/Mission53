import SwiftUI

enum Theme {
    static let charcoal = Color(red: 21/255, green: 27/255, blue: 32/255)
    static let panel = Color(red: 37/255, green: 46/255, blue: 52/255)
    static let olive = Color(red: 120/255, green: 135/255, blue: 75/255)
    static let lime = Color(red: 194/255, green: 213/255, blue: 75/255)
    static let muted = Color(red: 161/255, green: 169/255, blue: 174/255)
}
struct Panel<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18).background(Theme.panel, in: RoundedRectangle(cornerRadius: 18))
    }
}
struct MissionButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).frame(maxWidth: .infinity)
            .padding(15).foregroundStyle(Theme.charcoal)
            .background(Theme.lime.opacity(configuration.isPressed ? 0.7 : 1), in: RoundedRectangle(cornerRadius: 12))
    }
}
struct SafetyCard: View {
    var body: some View {
        Panel {
            Label("Train safely", systemImage: "shield.checkered").font(.headline)
            Text("Follow your clinician’s limits. Start easy, breathe normally and use stable support. Stop for new or worsening joint or radiating nerve pain. If you have chest pressure, fainting or severe or unusual breathlessness, stop and seek emergency medical help.")
                .font(.footnote).foregroundStyle(Theme.muted)
        }
    }
}
