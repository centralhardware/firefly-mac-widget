import Foundation

/// Server URL + token, stored at ~/.config/firefly-widget/config.json (mode 600).
/// The real home is used on purpose: inside the widget's sandbox, NSHomeDirectory() is the container.
struct Config: Codable, Equatable {
    var baseURL: String
    var token: String
    var currency: String = "EUR"
    /// Ids of accounts hidden from the widget's list (still counted in net worth). Optional so old configs decode.
    var hiddenAccounts: [String]? = nil

    static var fileURL: URL {
        let home = String(cString: getpwuid(getuid())!.pointee.pw_dir)
        return URL(fileURLWithPath: home).appendingPathComponent(".config/firefly-widget/config.json")
    }

    static func load() -> Config? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(Config.self, from: data)
    }

    func save() throws {
        let dir = Config.fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try enc.encode(self).write(to: Config.fileURL, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: Config.fileURL.path)
    }
}
