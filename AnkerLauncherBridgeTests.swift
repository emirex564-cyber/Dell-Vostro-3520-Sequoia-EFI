import Foundation

@main struct AnkerLauncherBridgeTests {
    static func main() throws {
        var checks = 0
        func check(_ value: Bool, _ message: String) {
            precondition(value, message)
            checks += 1
        }

        let hash = String(repeating: "a", count: 64)
        let page = """
        <a href="https://ankergames.net/api/v1/launcher-files/v0.1.39/AnkerLauncher-win-Setup.exe">Download installer</a>
        <h3>Windows</h3><p>File integrity</p><p>SHA-256 <code>\(hash)</code></p>
        """
        let release = try AnkerLauncherBridge.release(from: page)
        check(release.version == "0.1.39", "Read the official Windows launcher version")
        check(release.url.host == "ankergames.net", "Only accept the official AnkerGames host")
        check(release.sha256 == hash, "Read the published SHA-256")

        let hostile = page.replacingOccurrences(of: "https://ankergames.net", with: "https://example.invalid")
        do {
            _ = try AnkerLauncherBridge.release(from: hostile)
            fatalError("Rejected an untrusted installer host")
        } catch { checks += 1 }

        let root = URL(fileURLWithPath: "/private/tmp/anker-launcher-tests-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let paths = AppPaths(
            bottle: root,
            wine: URL(fileURLWithPath: "/usr/bin/true"),
            support: root.appendingPathComponent("support")
        )
        let executable = root
            .appendingPathComponent("drive_c", isDirectory: true)
            .appendingPathComponent("users", isDirectory: true)
            .appendingPathComponent("test", isDirectory: true)
            .appendingPathComponent("AppData", isDirectory: true)
            .appendingPathComponent("Local", isDirectory: true)
            .appendingPathComponent("AnkerLauncher", isDirectory: true)
            .appendingPathComponent("app-0.1.39", isDirectory: true)
            .appendingPathComponent("Anker Launcher.exe")
        try FileManager.default.createDirectory(at: executable.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data([0x4d, 0x5a]).write(to: executable)
        check(AnkerLauncherBridge.installedExecutable(paths: paths)?.path == executable.standardizedFileURL.path, "Find the installed official launcher under the Wine user profile")

        print("PASS: Anker Launcher bridge checks (\(checks))")
    }
}
