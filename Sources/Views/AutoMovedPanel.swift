import SwiftUI

struct AutoMovedPanel: View {
    let record: DayRecord
    @State private var expanded = true

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
            } label: {
                HStack {
                    Text("AUTO-MOVED / MISSED")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1)
                        .foregroundStyle(Theme.muted)
                    Spacer()
                    if !record.moves.isEmpty {
                        Text("\(record.moves.count)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Theme.bg)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Theme.accent)
                            .clipShape(Capsule())
                    }
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.muted)
                        .rotationEffect(.degrees(expanded ? 0 : -90))
                }
            }
            .buttonStyle(.plain)

            if expanded {
                if record.moves.isEmpty {
                    Text("Nothing has been moved or missed yet.")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                } else {
                    ForEach(record.moves.reversed()) { move in
                        MoveRow(move: move)
                        if move.id != record.moves.first?.id {
                            Divider().background(Theme.line)
                        }
                    }
                }
            }
        }
        .card()
    }
}

struct MoveRow: View {
    let move: MoveEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(TimeUtil.hhmm(fromISO: move.at))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.muted)
                Text(move.actionLabel)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(colorFor(move.action))
                if move.undone == true {
                    Text("undone")
                        .font(.caption2)
                        .foregroundStyle(Theme.muted)
                }
            }
            Text(move.title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.text)
            if let from = move.from {
                Text(from + (move.to.map { " → \($0)" } ?? ""))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.muted)
            }
            Text(move.reason)
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
        .opacity(move.undone == true ? 0.55 : 1)
        .padding(.vertical, 3)
    }

    private func colorFor(_ action: String) -> Color {
        switch action {
        case "moved": return Theme.warn
        case "carried": return Theme.warn
        case "missed-fixed": return Theme.danger
        default: return Theme.muted
        }
    }
}
