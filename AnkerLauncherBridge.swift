import Foundation
import CryptoKit

struct AnkerLauncherRelease: Sendable {
    let version: String
    let url: URL
    let sha256: String
}

/// Companion for the official, closed-source Anker Launcher.
/// This app only downloads and verifies the official Windows installer, then starts it in Wine.
/// Game downloads and account authentication remain inside AnkerGames' own launcher.
enum AnkerLauncherBridge {
    static let pageURL = URL(string: "https://ankergames.net/launcher")!
    static let signInURL = URL(string: "https://ankergames.net/link-device")!

    static func release(from html: String) throws -> AnkerLauncherRelease {
        guard let link = captures(
            #"href\s*=\s*["'](https://ankergames\.net/api/v1/launcher-files/v([0-9][0-9A-Za-z._-]*)/AnkerLauncher-win-Setup\.exe)["']"#,
            in: html
        ), link.count > 2,
        let url = URL(string: link[1]),
        url.scheme == "https", url.host == "ankergames.net" else {
            throw HelperError.message("The official AnkerGames page did not publish a recognised Windows launcher link.")
        }

        guard let marker = html.range(of: "File integrity", options: .caseInsensitive) else {
            throw HelperError.message("The official launcher page did not publish a Windows installer checksum.")
        }
        let integritySection = String(html[marker.upperBound...].prefix(1800))
        guard let hash = captures(#"(?is)SHA-256.{0,500}?([a-f0-9]{64})"#, in: integritySection),
              hash.count > 1 else {
            throw HelperError.message("Could not read the official Windows installer SHA-256. Nothing was installed.")
        }
        return AnkerLauncherRelease(version: link[2], url: url, sha256: hash[1].lowercased())
    }

    static func installerHash(_ file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var digest = SHA256()
        while let chunk = try handle.read(upToCount: 1024 * 1024), !chunk.isEmpty {
            digest.update(data: chunk)
        }
        return digest.finalize().map { String(format: "%02x", $0) }.joined()
    }

    static func install(paths: AppPaths) async throws -> String {
        guard paths.wine.exists, RuntimeEnvironment.is64BitBottle(paths.bottle) else {
            throw HelperError.message("Set up a 64-bit Wine prefix before installing the official launcher.")
        }
        guard FileManager.default.fileExists(atPath: paths.bottle.path) else {
            throw HelperError.message("The selected Wine prefix does not exist.")
        }

        let (pageBytes, pageResponse) = try await URLSession.shared.data(from: pageURL)
        guard (pageResponse as? HTTPURLResponse)?.statusCode == 200,
              let html = String(data: pageBytes, encoding: .utf8) else {
            throw HelperError.message("Could not read the official AnkerGames launcher page.")
        }
        let release = try Self.release(from: html)

        var request = URLRequest(url: release.url)
        request.timeoutInterval = 180
        let (temporaryFile, response) = try await URLSession.shared.download(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw HelperError.message("The official AnkerGames installer download failed.")
        }
        let values = try temporaryFile.resourceValues(forKeys: [.fileSizeKey])
        guard let size = values.fileSize, (10_000_000...120_000_000).contains(size) else {
            throw HelperError.message("The downloaded installer has an unexpected size. It was not run.")
        }
        let handle = try FileHandle(forReadingFrom: temporaryFile)
        let magic = try handle.read(upToCount: 2) ?? Data()
        try? handle.close()
        guard magic == Data([0x4d, 0x5a]) else {
            throw HelperError.message("The downloaded file is not a Windows executable. It was not run.")
        }
        let actualHash = try installerHash(temporaryFile)
        guard actualHash == release.sha256 else {
            throw HelperError.message("The AnkerGames installer SHA-256 did not match the official page. It was not run.")
        }

        let installer = paths.support.appendingPathComponent("Installers/AnkerLauncher-\(release.version)-Setup.exe")
        try FileManager.default.createDirectory(at: installer.deletingLastPathComponent(), withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: installer.path) {
            try FileManager.default.removeItem(at: installer)
        }
        try FileManager.default.moveItem(at: temporaryFile, to: installer)

        let lock = try LaunchLock(paths.bottle.appendingPathComponent(".helper-launch.lock"))
        defer { withExtendedLifetime(lock) {} }
        let service = WineService(paths: paths)
        let result = try service.command(["--no-wait", "--cx-app", paths.windows(installer)])
        guard result.status == 0 else {
            throw HelperError.message("Wine could not start the official AnkerGames installer. Check the Wine prefix and try again.")
        }
        return "Official Anker Launcher \(release.version) was verified and its installer was opened in Wine. Finish the installer, then choose Launch."
    }

    static func installedExecutable(paths: AppPaths) -> URL? {
        let fm = FileManager.default
        let drive = paths.bottle.appendingPathComponent("drive_c", isDirectory: true)
        let usersRoot = drive.appendingPathComponent("users", isDirectory: true)
        guard let users = try? fm.contentsOfDirectory(
            at: usersRoot,
            includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        for user in users {
            let appData = user.appendingPathComponent("AppData", isDirectory: true)
            let local = appData.appendingPathComponent("Local", isDirectory: true)
            let roots = [
                local.appendingPathComponent("AnkerLauncher", isDirectory: true),
                local.appendingPathComponent("Anker Launcher", isDirectory: true),
                local.appendingPathComponent("Programs", isDirectory: true).appendingPathComponent("AnkerLauncher", isDirectory: true),
                local.appendingPathComponent("Programs", isDirectory: true).appendingPathComponent("Anker Launcher", isDirectory: true)
            ]
            for root in roots {
                if let executable = findLauncherExecutable(in: root, depth: 0) {
                    return executable
                }
            }
        }
        return nil
    }

    private static func findLauncherExecutable(in directory: URL, depth: Int) -> URL? {
        guard depth <= 5 else { return nil }
        let fm = FileManager.default
        guard let children = try? fm.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        for child in children {
            guard let metadata = try? child.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]),
                  metadata.isSymbolicLink != true else { continue }
            let name = child.deletingPathExtension().lastPathComponent.lowercased()
            if child.pathExtension.lowercased() == "exe",
               name.contains("anker"),
               !name.contains("update"),
               !name.contains("uninstall"),
               !name.contains("setup"),
               metadata.isRegularFile == true {
                return child.standardizedFileURL
            }
        }

        for child in children {
            guard let metadata = try? child.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
                  metadata.isDirectory == true,
                  metadata.isSymbolicLink != true else { continue }
            if let found = findLauncherExecutable(in: child, depth: depth + 1) {
                return found
            }
        }
        return nil
    }

    static func launch(paths: AppPaths) throws -> String {
        guard let executable = installedExecutable(paths: paths) else {
            throw HelperError.message("Anker Launcher was not found in this Wine prefix. Install it first, finish the Windows setup window, then try again.")
        }
        guard executable.path.hasPrefix(paths.bottle.appendingPathComponent("drive_c").path + "/") else {
            throw HelperError.message("The detected launcher is outside the selected Wine prefix. Launch was stopped.")
        }
        let lock = try LaunchLock(paths.bottle.appendingPathComponent(".helper-launch.lock"))
        defer { withExtendedLifetime(lock) {} }
        let service = WineService(paths: paths)
        let result = try service.command(["--no-wait", "--cx-app", paths.windows(executable)])
        guard result.status == 0 else {
            throw HelperError.message("Wine could not start Anker Launcher.")
        }
        return "Opened the official Anker Launcher. Sign in there using its device-code flow."
    }

    private static func captures(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let source = text as NSString
        guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: source.length)) else {
            return nil
        }
        return (0..<match.numberOfRanges).map { index in
            let range = match.range(at: index)
            return range.location == NSNotFound ? "" : source.substring(with: range)
        }
    }
}
