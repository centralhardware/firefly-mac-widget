import Foundation

struct Account: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let balance: Double
    let currency: String
    /// Balance in the display currency; nil when no rate was available.
    var converted: Double?
}

struct Snapshot: Codable {
    /// Accounts shown in the widget (hidden ones filtered out).
    let accounts: [Account]
    /// Every account, hidden ones included; the settings window lists these as toggles.
    var allAccounts: [Account] = []
    /// Net worth over all accounts, hidden ones included.
    let total: Double
    let currency: String
    let date: Date
}

enum FireflyError: LocalizedError {
    case notConfigured, http(Int), badURL
    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Open Firefly Widget to set the server and token"
        case .http(let c): return "Firefly returned HTTP \(c)"
        case .badURL: return "Invalid server URL"
        }
    }
}

enum Firefly {
    private struct Page: Decodable {
        struct Item: Decodable {
            let id: String
            let attributes: Attrs
        }
        struct Attrs: Decodable {
            let name: String
            let active: Bool?
            let current_balance: String?
            let currency_code: String?
            let include_net_worth: Bool?
        }
        struct Meta: Decodable {
            struct Pagination: Decodable { let current_page: Int; let total_pages: Int }
            let pagination: Pagination
        }
        let data: [Item]
        let meta: Meta
    }

    private struct Rates: Decodable { let rates: [String: Double] }

    static func fetch(_ cfg: Config) async throws -> Snapshot {
        var accounts: [Account] = []
        var page = 1
        while true {
            let base = cfg.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
            guard let url = URL(string: "\(base)/api/v1/accounts?type=asset&limit=100&page=\(page)") else {
                throw FireflyError.badURL
            }
            var req = URLRequest(url: url)
            req.setValue("Bearer \(cfg.token)", forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            let (data, resp) = try await URLSession.shared.data(for: req)
            if let code = (resp as? HTTPURLResponse)?.statusCode, code != 200 { throw FireflyError.http(code) }
            let p = try JSONDecoder().decode(Page.self, from: data)
            for item in p.data where item.attributes.active != false && item.attributes.include_net_worth != false {
                let bal = Double(item.attributes.current_balance ?? "0") ?? 0
                if abs(bal) < 0.005 { continue }
                accounts.append(Account(id: item.id, name: item.attributes.name, balance: bal,
                                        currency: item.attributes.currency_code ?? cfg.currency))
            }
            if p.meta.pagination.current_page >= p.meta.pagination.total_pages { break }
            page += 1
        }

        // Firefly keeps no usable native balance here, so convert with public daily rates.
        let rates = (try? await fetchRates(cfg.currency)) ?? [:]
        for i in accounts.indices {
            let a = accounts[i]
            if a.currency == cfg.currency { accounts[i].converted = a.balance }
            else if let r = rates[a.currency], r > 0 { accounts[i].converted = a.balance / r }
        }
        accounts.sort { abs($0.converted ?? 0) > abs($1.converted ?? 0) }
        let total = accounts.compactMap(\.converted).reduce(0, +)
        let hidden = Set(cfg.hiddenAccounts ?? [])
        return Snapshot(accounts: accounts.filter { !hidden.contains($0.id) }, allAccounts: accounts,
                        total: total, currency: cfg.currency, date: Date())
    }

    private static func fetchRates(_ base: String) async throws -> [String: Double] {
        let url = URL(string: "https://open.er-api.com/v6/latest/\(base)")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(Rates.self, from: data).rates
    }

    static func format(_ value: Double, _ currency: String, compact: Bool = false) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = currency
        f.maximumFractionDigits = compact || abs(value) >= 1000 ? 0 : 2
        return f.string(from: NSNumber(value: value)) ?? "\(value) \(currency)"
    }
}
