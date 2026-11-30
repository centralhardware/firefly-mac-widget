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
    @State private var hidden = Set(Config.load()?.hiddenAccounts ?? [])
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
                Section {
                    LabeledContent("Net worth", value: Firefly.format(s.total, s.currency))
                    ForEach(s.allAccounts) { a in
                        Toggle(isOn: shown(a.id)) {
                            LabeledContent(a.name, value: Firefly.format(a.balance, a.currency))
                        }
                    }
                } header: {
                    Text("Accounts")
                } footer: {
                    Text("Unchecked accounts are hidden from the widget's list but still count toward net worth.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .padding(.bottom, 8)
    }

    private func shown(_ id: String) -> Binding<Bool> {
        Binding(
            get: { !hidden.contains(id) },
            set: { on in
                if on { hidden.remove(id) } else { hidden.insert(id) }
                saveHidden()
            })
    }

    /// Persist the picker immediately, so toggling doesn't need another Save & Test.
    private func saveHidden() {
        guard var cfg = Config.load() else { return }
        cfg.hiddenAccounts = hidden.sorted()
        do {
            try cfg.save()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            status = error.localizedDescription
        }
    }

    private func saveAndTest() async {
        let cfg = Config(baseURL: baseURL, token: token, currency: currency.uppercased(),
                         hiddenAccounts: hidden.sorted())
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
