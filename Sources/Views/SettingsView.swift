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
                    TextField("100.114.177.86:8765", text: $addressDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    SecureField("paste the access token", text: $tokenDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Your PC")
                } footer: {
                    Text("Address: the PC that runs the daily command center, including the port. Leave http:// off - it is added automatically.\n\nToken: open C:\\Users\\drahm\\daily\\mobile-token.txt on the PC and paste the line. You can also paste the whole URL from start-mobile.cmd - the token is pulled out of it for you.")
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
        var address = addressDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        var token = tokenDraft.trimmingCharacters(in: .whitespacesAndNewlines)

        // If the whole URL from start-mobile.cmd was pasted, pull the token
        // out of the query string instead of trying to use it as the address.
        if let cut = address.range(of: "?token=") {
            let tail = String(address[cut.upperBound...])
            let extracted = tail.split(separator: "&").first.map(String.init) ?? tail
            if !extracted.isEmpty { token = extracted }
            address = String(address[..<cut.lowerBound])
        }
        while address.hasSuffix("/") { address.removeLast() }

        store.serverAddress = address
        store.token = token
        Task {
            await store.refresh()
            if store.isConnected { dismiss() }
        }
    }
}
