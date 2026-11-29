import SwiftUI
import WidgetKit

struct Entry: TimelineEntry {
    let date: Date
    let snapshot: Snapshot?
    let error: String?

    static let placeholder = Entry(date: .now, snapshot: Snapshot(
        accounts: [Account(id: "1", name: "Deposit", balance: 31090, currency: "EUR", converted: 31090),
                   Account(id: "2", name: "Cash", balance: 3200, currency: "USD", converted: 2950),
                   Account(id: "3", name: "Salary", balance: 1700, currency: "EUR", converted: 1700)],
        total: 35740, currency: "EUR", date: .now), error: nil)
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { .placeholder }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        if context.isPreview { completion(.placeholder); return }
        Task { completion(await load()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        Task {
            let entry = await load()
            completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(15 * 60))))
        }
    }

    private func load() async -> Entry {
        guard let cfg = Config.load() else {
            return Entry(date: .now, snapshot: nil, error: FireflyError.notConfigured.localizedDescription)
        }
        do { return Entry(date: .now, snapshot: try await Firefly.fetch(cfg), error: nil) }
        catch { return Entry(date: .now, snapshot: nil, error: error.localizedDescription) }
    }
}

struct BalanceView: View {
    @Environment(\.widgetFamily) var family
    let entry: Entry

    var rows: Int {
        switch family {
        case .systemSmall: return 3
        case .systemMedium: return 4
        default: return 10
        }
    }

    var body: some View {
        if let s = entry.snapshot {
            VStack(alignment: .leading, spacing: 4) {
                Text("Net worth").font(.caption).foregroundStyle(.secondary)
                Text(Firefly.format(s.total, s.currency, compact: true))
                    .font(.title2.weight(.semibold)).monospacedDigit()
                    .minimumScaleFactor(0.6).lineLimit(1)
                Divider().padding(.vertical, 2)
                ForEach(s.accounts.prefix(rows)) { a in
                    HStack {
                        Text(a.name).lineLimit(1)
                        Spacer(minLength: 4)
                        Text(Firefly.format(a.balance, a.currency, compact: family == .systemSmall))
                            .monospacedDigit()
                            .foregroundStyle(a.balance < 0 ? .red : .primary)
                    }
                    .font(.caption)
                }
                Spacer(minLength: 0)
                Text(s.date, style: .time).font(.caption2).foregroundStyle(.tertiary)
            }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                Text(entry.error ?? "No data").font(.caption)
            }
        }
    }
}

@main
struct BalanceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FireflyBalances", provider: Provider()) { entry in
            BalanceView(entry: entry).containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Firefly Balances")
        .description("Asset account balances and net worth from Firefly III.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
