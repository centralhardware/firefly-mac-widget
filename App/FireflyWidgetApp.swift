import SwiftUI
import WidgetKit

@main
struct FireflyWidgetApp: App {
    var body: some Scene {
        WindowGroup("Firefly Widget") {
            SettingsView().frame(width: 460)
        }
        .windowResizability(.contentSize)
    }
}

struct SettingsView: View {
    @State private var baseURL = Config.load()?.baseURL ?? "https://firefly.centralhardware.me"
    @State private var token = Config.load()?.token ?? ""
    @State private var currency = Config.load()?.currency ?? "EUR"
    @State private var status = ""
    @State private var snapshot: Snapshot?

    var body: some View {
        Form {
            Section {
                TextField("Server URL", text: $baseURL)
                SecureField("Personal access token", text: $token)
                TextField("Display currency", text: $currency)
            } footer: {
                Text("Create a token in Firefly → Options → Profile → OAuth → Personal Access Tokens.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Text(status).font(.callout).foregroundStyle(.secondary).lineLimit(2)
                Spacer()
                Button("Save & Test") { Task { await saveAndTest() } }
                    .keyboardShortcut(.defaultAction)
                    .disabled(token.isEmpty || baseURL.isEmpty)
            }
            if let s = snapshot {
                Section("Preview") {
                    LabeledContent("Net worth", value: Firefly.format(s.total, s.currency))
                    ForEach(s.accounts) { a in
                        LabeledContent(a.name, value: Firefly.format(a.balance, a.currency))
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding(.bottom, 8)
    }

    private func saveAndTest() async {
        let cfg = Config(baseURL: baseURL, token: token, currency: currency.uppercased())
        do {
            try cfg.save()
            snapshot = try await Firefly.fetch(cfg)
            WidgetCenter.shared.reloadAllTimelines()
            status = "Saved. Add the widget from the desktop's Edit Widgets menu."
        } catch {
            status = error.localizedDescription
        }
    }
}
