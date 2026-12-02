import SwiftUI

struct NotesCard: View {
    @ObservedObject var store: ServerStore
    @State private var draft = ""
    @FocusState private var editorFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("NOTES")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1)
                    .foregroundStyle(Theme.muted)
                Spacer()
                if !draft.isEmpty, draft != store.notesDraft {
                    Text("unsaved")
                        .font(.caption2)
                        .foregroundStyle(Theme.warn)
                }
            }

            TextEditor(text: $draft)
                .focused($editorFocused)
                .font(.callout)
                .foregroundStyle(Theme.text)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 80)
                .padding(8)
                .background(Theme.panel2)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )

            HStack {
                Button {
                    store.notesDraft = draft
                    Task { await store.saveNotes() }
                } label: {
                    Label("Save notes", systemImage: "square.and.arrow.down")
                        .font(.footnote.weight(.medium))
                }
                .buttonStyle(.bordered)
                .tint(Theme.accent)
                .disabled(draft == store.notesDraft)

                Spacer()
            }
        }
        .card()
        .onAppear {
            draft = store.notesDraft
        }
        .onChange(of: store.notesDraft) { _, newValue in
            if !editorFocused {
                draft = newValue
            }
        }
    }
}
