import SwiftUI

struct ScheduleList: View {
    @ObservedObject var store: ServerStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SCHEDULE")
                .font(.system(size: 11, weight: .semibold))
                .tracking(1)
                .foregroundStyle(Theme.muted)

            if let blocks = store.record?.blocks {
                ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                    BlockRow(block: block) {
                        Task { await store.toggle(block) }
                    } onMissed: {
                        Task { await store.markMissed(block) }
                    }
                    if index < blocks.count - 1 {
                        Divider().background(Theme.line)
                    }
                }
            }
        }
        .card()
    }
}

struct BlockRow: View {
    let block: DayBlock
    let onToggle: () -> Void
    let onMissed: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Button(action: onToggle) {
                Image(systemName: block.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 19))
                    .foregroundStyle(block.isDone ? Theme.accent : Theme.muted)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(block.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(block.isDone ? Theme.muted : Theme.text)
                        .strikethrough(block.isDone, color: Theme.muted)
                    TagView(text: block.category, color: Theme.categoryColor(block.category))
                    if block.isMoved { TagView(text: "moved", color: Theme.warn) }
                    if block.isMissed { TagView(text: "missed", color: Theme.danger) }
                }

                if block.isMoved, let original = block.originalStart {
                    Text("Originally \(original) – \(block.originalEnd ?? "")")
                        .font(.caption)
                        .foregroundStyle(Theme.warn.opacity(0.9))
                } else if block.isMissed {
                    Text(block.movedReason ?? "Fixed item - missed. Make it up later.")
                        .font(.caption)
                        .foregroundStyle(Theme.danger.opacity(0.9))
                } else if let note = block.note, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 6) {
                Text("\(block.start) – \(block.end)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.muted)
                if !block.isDone {
                    Button("missed", action: onMissed)
                        .font(.caption2)
                        .foregroundStyle(Theme.muted)
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                        .tint(Theme.muted)
                }
            }
        }
        .padding(.vertical, 5)
        .opacity(block.isDone ? 0.6 : 1)
    }
}
