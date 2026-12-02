import Foundation
import SwiftUI

@MainActor
final class ServerStore: ObservableObject {

    // MARK: Settings (persisted)

    @Published var serverAddress: String { didSet { persistSettings() } }
    @Published var token: String { didSet { persistSettings() } }
    @Published var notesDraft: String = ""

    // MARK: Live state

    @Published var record: DayRecord?
    @Published var state: AppState?
    @Published var current: DayBlock?
    @Published var next: DayBlock?
    @Published var nowStamp: String = ""
    @Published var isLoading = false
    @Published var isConnected = false
    @Published var errorMessage: String?
    @Published var banner: String?

    private var pollTask: Task<Void, Never>?

    private let addressKey = "daily.serverAddress"
    private let tokenKey = "daily.token"

    init() {
        let defaults = UserDefaults.standard
        let savedAddress = defaults.string(forKey: addressKey) ?? ""
        let savedToken = defaults.string(forKey: tokenKey) ?? ""
        // Default to the Tailscale address so it works from any network.
        serverAddress = savedAddress.isEmpty ? "100.114.177.86:8765" : savedAddress
        token = savedToken
    }

    private func persistSettings() {
        let defaults = UserDefaults.standard
        defaults.set(serverAddress, forKey: addressKey)
        defaults.set(token, forKey: tokenKey)
    }

    var nowHHMM: String { TimeUtil.hhmm(fromISO: nowStamp) }

    /// True when the user has filled in enough to try connecting.
    var hasConfiguration: Bool {
        !serverAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: Networking

    private func client() throws -> APIClient {
        try APIClient(address: serverAddress, token: token)
    }

    func refresh(silent: Bool = false) async {
        guard hasConfiguration else {
            record = nil
            isConnected = false
            return
        }
        if !silent { isLoading = true }
        defer { isLoading = false }

        do {
            let api = try client()
            let response = try await api.fetchState()
            apply(response)
            isConnected = true
            errorMessage = nil
        } catch {
            isConnected = false
            if !silent {
                errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    private func apply(_ response: StateResponse) {
        record = response.record
        state = response.state
        current = response.current
        next = response.next
        nowStamp = response.now
        if notesDraft.isEmpty || notesDraft != record?.notes {
            notesDraft = record?.notes ?? ""
        }
    }

    /// Fajr tomorrow, taken from the day records the server already sends.
    var tomorrowFajr: String? {
        guard let today = record?.date,
              let days = state?.days,
              let tomorrowKey = TimeUtil.nextDay(afterISO: today) else { return nil }
        return days[tomorrowKey]?.prayerTimes.fajr
    }

    private func apply(_ response: ActionResponse, bannerText: String? = nil) {
        record = response.record
        current = response.current
        next = response.next
        if let bannerText { banner = bannerText }
    }

    // MARK: Actions

    func toggle(_ block: DayBlock) async {
        do {
            let api = try client()
            let response = try await api.toggle(id: block.id, done: !block.isDone)
            apply(response, bannerText: block.isDone ? "Reopened \(block.title)" : "Done - \(block.title)")
            isConnected = true
            errorMessage = nil
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    func markMissed(_ block: DayBlock) async {
        do {
            let api = try client()
            let response = try await api.markMissed(id: block.id)
            let message = response.moves?.first?.reason ?? "Marked missed."
            let label = response.moves?.first?.actionLabel ?? "missed"
            apply(response, bannerText: "\(label) - \(block.title)\n\(message)")
            isConnected = true
            errorMessage = nil
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    func runChecker() async {
        do {
            let api = try client()
            let response = try await api.runChecker()
            let moves = response.moves ?? []
            let text: String
            if moves.isEmpty {
                text = "Checker ran - nothing was overdue, no changes."
            } else {
                text = "Checker ran - \(moves.count) item(s) handled:\n" + moves.map { "• \($0.title): \($0.reason)" }.joined(separator: "\n")
            }
            apply(response, bannerText: text)
            isConnected = true
            errorMessage = nil
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    func refreshPrayerTimes() async {
        do {
            let api = try client()
            let response = try await api.refreshPrayerTimes()
            let p = response.prayerTimes
            apply(response, bannerText: p.map {
                "Prayer times refreshed\nFajr \($0.fajr)  •  Dhuhr \($0.dhuhr)  •  Asr \($0.asr)  •  Maghrib \($0.maghrib)"
            } ?? "Prayer times refreshed")
            isConnected = true
            errorMessage = nil
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    func undoMoves() async {
        do {
            let api = try client()
            let response = try await api.undoMoves()
            let restored = response.restored ?? []
            apply(response, bannerText: restored.isEmpty
                  ? "Nothing to undo."
                  : "Restored \(restored.count) item(s) to their original slots.")
            isConnected = true
            errorMessage = nil
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    func saveNotes() async {
        do {
            let api = try client()
            try await api.saveNotes(notesDraft)
            record?.notes = notesDraft
            banner = "Notes saved."
            errorMessage = nil
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    func clearBanner() {
        banner = nil
    }

    // MARK: Polling

    func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                if Task.isCancelled { break }
                await self?.refresh(silent: true)
            }
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
    }
}
