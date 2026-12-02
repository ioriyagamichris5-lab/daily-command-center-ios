import SwiftUI

struct FreeWindowPanel: View {
    let record: DayRecord

    /// The real open time inside the window, with prayer carved out.
    private var gaps: [(start: String, end: String, minutes: Int)] {
        guard let window = record.freeWindow else { return [] }
        guard let windowStart = TimeUtil.minutes(window.start),
              let windowEnd = TimeUtil.minutes(window.end) else { return [] }

        let occupied = record.blocks
            .filter { $0.start != "" && $0.end != "" }
            .compactMap { block -> (Int, Int)? in
                guard let s = TimeUtil.minutes(block.start), let e = TimeUtil.minutes(block.end) else { return nil }
                return (s, e)
            }
            .sorted { $0.0 < $1.0 }

        var result: [(String, String, Int)] = []
        var cursor = windowStart
        for (start, end) in occupied {
            if end <= cursor || start >= windowEnd { continue }
            if start > cursor {
                result.append((fmt(cursor), fmt(min(start, windowEnd)), min(start, windowEnd) - cursor))
            }
            cursor = max(cursor, end)
        }
        if cursor < windowEnd {
            result.append((fmt(cursor), fmt(windowEnd), windowEnd - cursor))
        }
        return result.map { (start: $0.0, end: $0.1, minutes: $0.2) }
    }

    private func fmt(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("FREE WINDOW")
                .font(.system(size: 11, weight: .semibold))
                .tracking(1)
                .foregroundStyle(Theme.muted)

            if let window = record.freeWindow {
                Text("\(window.start) – \(window.end) · \(window.label)")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)

                let prayerInside = record.blocks.contains {
                    $0.category == "prayer"
                    && (TimeUtil.minutes($0.start) ?? -1) >= (TimeUtil.minutes(window.start) ?? 0)
                    && (TimeUtil.minutes($0.end) ?? 0) <= (TimeUtil.minutes(window.end) ?? 0)
                }

                if prayerInside {
                    Text("Prayer is carved out, so the real open time is:")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }

                FlowChips(items: gaps.map { "\($0.start)-\($0.end) (\($0.minutes)m)" })

                if let suggestions = window.suggestions, !suggestions.isEmpty {
                    Text("Optional light picks:")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                    FlowChips(items: suggestions.map { "\($0.title) ~\($0.minutes)m" }, style: .muted)
                }
            } else {
                Text("No rigid free window on a free day.")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
        }
        .card()
    }
}

/// Simple wrapping row of chips (iOS 16 has no native flow layout).
struct FlowChips: View {
    let items: [String]
    var style: ChipStyle = .accent

    enum ChipStyle { case accent, muted }

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 6)], alignment: .leading, spacing: 6) {
            ForEach(items, id: \.self) { item in
                Text(item)
                    .font(.caption)
                    .foregroundStyle(style == .accent ? Theme.accent : Theme.muted)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Theme.panel2)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
            }
        }
    }
}
