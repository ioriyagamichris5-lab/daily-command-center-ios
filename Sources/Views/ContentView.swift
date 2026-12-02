import SwiftUI

struct ContentView: View {
    @StateObject private var store = ServerStore()
    @State private var showingSettings = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()

                if store.record == nil {
                    setupState
                } else {
                    dashboard
                }
            }
            .navigationTitle("Daily Command Center")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if let record = store.record {
                        Text(record.dayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        Task { await store.refreshPrayerTimes() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Refresh prayer times")

                    Button {
                        Task { await store.runChecker() }
                    } label: {
                        Image(systemName: "checklist")
                    }
                    .accessibilityLabel("Run checker")

                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .toolbarBackground(Theme.panel, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .sheet(isPresented: $showingSettings) {
                SettingsView(store: store)
            }
            .task {
                await store.refresh()
                await store.startPolling()
            }
            .onDisappear { store.stopPolling() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Task { await store.refresh(silent: true) }
                } else {
                    store.stopPolling()
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Dashboard

    private var dashboard: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !store.isConnected {
                    offlineBanner
                }

                if let record = store.record {
                    if record.isFreeDay {
                        freeDayBanner
                    }

                    PrayerBar(record: record, nowHHMM: store.nowHHMM, tomorrowFajr: store.tomorrowFajr)

                    NowNextCard(current: store.current, next: store.next, record: record, nowHHMM: store.nowHHMM)

                    ScheduleList(store: store)

                    FreeWindowPanel(record: record)

                    AutoMovedPanel(record: record)

                    NotesCard(store: store)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .refreshable { await store.refresh() }
        .overlay(alignment: .bottom) {
            if let banner = store.banner {
                BannerView(text: banner) { store.clearBanner() }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: store.banner)
    }

    private var offlineBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.slash")
            Text("Can't reach your PC right now. Showing the last saved plan.")
                .font(.footnote)
        }
        .foregroundStyle(Theme.warn)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.warn.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.warn.opacity(0.45), lineWidth: 1))
    }

    private var freeDayBanner: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Free Day — no rigid schedule")
                .font(.headline)
                .foregroundStyle(Theme.blue)
            Text("Do what you see is best today. Ask for a plan if you want one.")
                .font(.footnote)
                .foregroundStyle(Theme.muted)
        }
        .card()
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.blue, lineWidth: 1))
    }

    // MARK: - Setup / error

    private var setupState: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "sun.horizon")
                .font(.system(size: 46))
                .foregroundStyle(Theme.accent)
            VStack(spacing: 6) {
                Text("Connect to your command center")
                    .font(.title3.weight(.semibold))
                Text("Enter the address of your PC's server and the access token.")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
            }
            if let error = store.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(Theme.danger)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            Button {
                showingSettings = true
            } label: {
                Label("Open settings", systemImage: "gearshape")
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Theme.accentDim)
                    .foregroundStyle(Theme.accent)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            if store.isLoading {
                ProgressView().tint(Theme.accent)
            }
            Spacer()
        }
        .padding(20)
    }
}

// MARK: - Banner

struct BannerView: View {
    let text: String
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(text)
                .font(.footnote)
                .foregroundStyle(Theme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(14)
        .background(Theme.panel2)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.accent, lineWidth: 1))
        .shadow(color: .black.opacity(0.4), radius: 12, y: 4)
    }
}
