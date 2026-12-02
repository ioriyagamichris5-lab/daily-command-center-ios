import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: ServerStore
    @Environment(\.dismiss) private var dismiss
    @State private var addressDraft = ""
    @State private var tokenDraft = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("192.168.10.18:8765", text: $addressDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    SecureField("access token", text: $tokenDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Your PC")
                } footer: {
                    Text("The address is the PC that runs the daily command center, including the port. Leave http:// off — it is added automatically.")
                }

                Section {
                    Button {
                        applyAndConnect()
                    } label: {
                        HStack {
                            Text("Save & connect")
                            Spacer()
                            if store.isLoading {
                                ProgressView()
                            } else {
                                Image(systemName: store.isConnected ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(store.isConnected ? Theme.accent : Theme.muted)
                            }
                        }
                    }
                    .disabled(addressDraft.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                if let record = store.record {
                    Section("Prayer times") {
                        LabeledContent("Fetched", value: record.prayerTimes.fetchedAt ?? "—")
                        LabeledContent("Method", value: record.prayerTimes.method ?? "—")
                        Button("Refresh prayer times now") {
                            Task { await store.refreshPrayerTimes() }
                        }
                    }

                    Section("Actions") {
                        Button("Run checker (reschedule missed items)") {
                            Task { await store.runChecker() }
                        }
                        Button("Undo moves") {
                            Task { await store.undoMoves() }
                        }
                    }

                    Section("Location") {
                        LabeledContent("City", value: store.record?.prayerTimes.source ?? "—")
                    }
                }

                if let error = store.errorMessage {
                    Section {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(Theme.danger)
                    }
                }

                Section {
                    Text("Your PC must be awake and on the same Wi-Fi. The daily command center starts automatically at logon and is reachable on your local network with the access token.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                addressDraft = store.serverAddress
                tokenDraft = store.token
            }
        }
        .preferredColorScheme(.dark)
    }

    private func applyAndConnect() {
        store.serverAddress = addressDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        store.token = tokenDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            await store.refresh()
            if store.isConnected { dismiss() }
        }
    }
}
