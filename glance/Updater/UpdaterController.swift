//
//  UpdaterController.swift
//  glance
//
//  Glance Island looks for a newer release on this fork's GitHub Releases page and sends people there to download it; it
//  doesn't install anything itself. Upstream Glance used Sparkle against its author's own update feed instead, and an
//  update from there would have replaced this fork with the official app.
//

import AppKit
import Observation

@Observable
@MainActor
final class UpdaterController {
    /// This fork's repository on GitHub, as "owner/name". GitHub redirects the API if the repository is renamed.
    static let repository = "alopex1105/Glance-Island"
    static let releasesPageURL = URL(string: "https://github.com/\(repository)/releases/latest")!
    private static let latestReleaseAPIURL = URL(string: "https://api.github.com/repos/\(repository)/releases/latest")!

    private static let automaticChecksKey = "GlanceIslandAutomaticallyChecksForUpdates"
    private static let lastAutomaticCheckKey = "GlanceIslandLastAutomaticUpdateCheck"
    /// Automatic checks run at most this often.
    private static let automaticCheckInterval: TimeInterval = 24 * 60 * 60

    /// False while a check is in flight, so the About page's button can't start a second one.
    private(set) var canCheckForUpdates = true

    /// True while an update alert is up, so `AppDelegate.windowWillClose` doesn't drop the Dock icon to `.accessory` under it.
    private(set) var isPresentingUpdateUI = false

    private var automaticChecksStorage: Bool

    /// Saved in the same `UserDefaults` domain as `GlanceSettings`, so "Clear all data" resets it too.
    var automaticallyChecksForUpdates: Bool {
        get { automaticChecksStorage }
        set {
            automaticChecksStorage = newValue
            UserDefaults.standard.set(newValue, forKey: UpdaterController.automaticChecksKey)
        }
    }

    init() {
        automaticChecksStorage = UserDefaults.standard.object(forKey: UpdaterController.automaticChecksKey) as? Bool ?? true
    }

    /// Called once onboarding is done (see `AppDelegate.startUpdaterIfNeeded()`): a quiet check, at most once a day, that
    /// only speaks up when there's something newer.
    func start() {
        guard automaticallyChecksForUpdates else { return }
        let lastCheck = UserDefaults.standard.object(forKey: Self.lastAutomaticCheckKey) as? Date ?? .distantPast
        guard Date().timeIntervalSince(lastCheck) >= Self.automaticCheckInterval else { return }
        Task { await check(userInitiated: false) }
    }

    /// "Check for Updates" on the About page: always answers, even when there's nothing new or the check failed.
    func checkForUpdates() {
        Task { await check(userInitiated: true) }
    }

    private func check(userInitiated: Bool) async {
        guard canCheckForUpdates else { return }
        canCheckForUpdates = false
        let latest = await Self.fetchLatestRelease()
        canCheckForUpdates = true

        let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"

        guard let latest else {
            guard userInitiated else { return }
            let alert = NSAlert()
            alert.messageText = "Couldn't check for updates"
            alert.informativeText = "Check your internet connection, or look for a new version on the Glance Island releases page."
            alert.addButton(withTitle: "Open Releases Page")
            alert.addButton(withTitle: "OK")
            if present(alert) == .alertFirstButtonReturn {
                NSWorkspace.shared.open(Self.releasesPageURL)
            }
            return
        }

        if !userInitiated {
            UserDefaults.standard.set(Date(), forKey: Self.lastAutomaticCheckKey)
        }

        if Self.isVersion(latest.version, newerThan: current) {
            let alert = NSAlert()
            alert.messageText = "Glance Island \(Self.displayVersion(latest.version)) is available"
            alert.informativeText = "You have version \(current). Download the new version, then drag it into Applications to replace this one."
            alert.addButton(withTitle: "Download")
            alert.addButton(withTitle: "Later")
            if present(alert) == .alertFirstButtonReturn {
                NSWorkspace.shared.open(latest.pageURL)
            }
        } else if userInitiated {
            let alert = NSAlert()
            alert.messageText = "You're up to date"
            alert.informativeText = "Glance Island \(current) is the newest version."
            alert.addButton(withTitle: "OK")
            _ = present(alert)
        }
    }

    /// Brings the app forward for the alert (it may have no windows and no Dock icon), then steps back afterwards if
    /// nothing else is open — the same thing `AppDelegate.windowWillClose` does when the Settings window closes.
    private func present(_ alert: NSAlert) -> NSApplication.ModalResponse {
        isPresentingUpdateUI = true
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        let response = alert.runModal()
        isPresentingUpdateUI = false
        let windowStillOpen = NSApp.windows.contains { $0.canBecomeMain && $0.isVisible }
        if !windowStillOpen {
            NSApp.setActivationPolicy(.accessory)
        }
        return response
    }

    private struct Release {
        /// The release's tag, e.g. "v1.0.1".
        let version: String
        let pageURL: URL
    }

    /// Nil if GitHub couldn't be reached, there's no published release yet, or the answer didn't parse.
    private static func fetchLatestRelease() async -> Release? {
        var request = URLRequest(url: latestReleaseAPIURL)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15
        guard let result = try? await URLSession.shared.data(for: request) else { return nil }
        let (data, response) = result
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String
        else { return nil }
        let pageURL = (json["html_url"] as? String).flatMap { URL(string: $0) } ?? releasesPageURL
        return Release(version: tag, pageURL: pageURL)
    }

    /// Compares the numbers in each version in order ("v1.2" vs "1.1.9"); a missing part counts as 0.
    static func isVersion(_ candidate: String, newerThan current: String) -> Bool {
        let new = numericParts(candidate)
        let old = numericParts(current)
        for index in 0..<max(new.count, old.count) {
            let newPart = index < new.count ? new[index] : 0
            let oldPart = index < old.count ? old[index] : 0
            if newPart != oldPart { return newPart > oldPart }
        }
        return false
    }

    private static func numericParts(_ version: String) -> [Int] {
        version.split(whereSeparator: { !("0"..."9").contains($0) }).compactMap { Int($0) }
    }

    private static func displayVersion(_ tag: String) -> String {
        tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    }
}
