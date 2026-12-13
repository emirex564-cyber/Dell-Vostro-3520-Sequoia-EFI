import AppKit
import SwiftUI

struct AnkerLauncherSetupView: View {
    @ObservedObject var store: LibraryStore
    @Environment(\.dismiss) private var dismiss
    @State private var working = false
    @State private var status = "The official Anker Launcher is not installed in this Wine prefix."

    private var canUseWine: Bool {
        store.runtimeReady && !store.busy && store.running.isEmpty && !working
    }
    private var isInstalled: Bool {
        AnkerLauncherBridge.installedExecutable(paths: store.paths) != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("ANKER GAMES").font(.system(size: 9, weight: .bold)).tracking(2).foregroundStyle(Theme.mint)
                    Text("Official launcher").font(.system(size: 27, weight: .semibold, design: .rounded))
                }
                Spacer()
                Button("Done") { dismiss() }.buttonStyle(MintButton(secondary: true))
            }

            Text("Manker keeps the AnkerGames catalogue. The official Anker Launcher handles account sign-in, downloads, resume, hash checks and extraction. This companion does not call private download APIs or store your account password.")
                .font(.system(size: 12)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 10) {
                Label(isInstalled ? "Launcher detected in this Wine prefix" : "Official Windows launcher", systemImage: isInstalled ? "checkmark.circle.fill" : "shippingbox")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isInstalled ? Theme.mint : Theme.text)
                Text("AnkerGames officially lists Windows and Linux builds, not macOS. This Windows build is being attempted through Wine on your Intel Hackintosh; Wine compatibility is experimental and has not been verified by AnkerGames.")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button(working ? "Working…" : "Download & install") { install() }
                        .buttonStyle(MintButton()).disabled(!canUseWine)
                    Button("Launch Anker Launcher") { launch() }
                        .buttonStyle(MintButton(secondary: true)).disabled(!canUseWine || !isInstalled)
                    Button("Check again") {
                        status = isInstalled ? "Official Anker Launcher is installed in this Wine prefix." : "Installer not detected yet. Finish its setup window, then check again."
                    }.buttonStyle(QuietButton()).disabled(working)
                }
                if !store.runtimeReady {
                    Text("First complete Connection setup and create/select a 64-bit Wine prefix.")
                        .font(.system(size: 10)).foregroundStyle(.orange)
                } else if !store.running.isEmpty {
                    Text("Close running games before installing or opening another Windows app.")
                        .font(.system(size: 10)).foregroundStyle(.orange)
                }
            }
            .padding(17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 9) {
                Text("ACCOUNT SIGN-IN").font(.system(size: 9, weight: .bold)).tracking(1.5).foregroundStyle(Theme.muted)
                Text("1. Launch the official app.  2. It displays an eight-character device code.  3. Open AnkerGames in your browser, sign in, and approve that code. Your password is entered only on AnkerGames.")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                Button("Open AnkerGames sign-in page") {
                    NSWorkspace.shared.open(AnkerLauncherBridge.signInURL)
                }.buttonStyle(MintButton(secondary: true))
            }
            .padding(17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 8) {
                Text("GAME FOLDER").font(.system(size: 9, weight: .bold)).tracking(1.5).foregroundStyle(Theme.muted)
                Text("In the official launcher, set the games folder to C:\\Games (the Manker Wine prefix's Games folder). When a download and extraction finish, return here and press Refresh library.")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button("Refresh library") { store.refresh() }.buttonStyle(MintButton(secondary: true)).disabled(store.busy)
                    Link("Official launcher page", destination: AnkerLauncherBridge.pageURL).font(.system(size: 11, weight: .medium)).tint(Theme.mint)
                }
            }
            .padding(17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14))

            Text(status).font(.system(size: 11)).foregroundStyle(Theme.mint).fixedSize(horizontal: false, vertical: true)
            Text("Security: the installer is fetched from ankergames.net and checked against the SHA-256 published on that same official page before Wine is allowed to run it. Manker never reads launcher credentials, device tokens or cookies.")
                .font(.system(size: 10)).foregroundStyle(Theme.muted.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
        }
        .padding(26)
        .frame(width: 620)
        .background(Theme.base)
        .foregroundStyle(Theme.text)
        .preferredColorScheme(.dark)
    }

    private func install() {
        guard canUseWine else { return }
        working = true
        status = "Reading the official launcher version and checksum…"
        let paths = store.paths
        Task {
            do {
                let message = try await AnkerLauncherBridge.install(paths: paths)
                status = message
            } catch {
                status = error.localizedDescription
            }
            working = false
        }
    }

    private func launch() {
        guard canUseWine else { return }
        working = true
        status = "Starting the official launcher…"
        let paths = store.paths
        Task {
            do {
                let message = try await Task.detached { try AnkerLauncherBridge.launch(paths: paths) }.value
                status = message
            } catch {
                status = error.localizedDescription
            }
            working = false
        }
    }
}
