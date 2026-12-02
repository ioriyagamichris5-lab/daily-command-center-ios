import SwiftUI

struct NowNextCard: View {
    let current: DayBlock?
    let next: DayBlock?
    let record: DayRecord
    let nowHHMM: String

    private var nowMinutes: Int { TimeUtil.minutes(nowHHMM) ?? -1 }

    /// True when we are inside the flexible afternoon/evening window.
    private var inFreeWindow: Bool {
        guard let window = record.freeWindow else { return false }
        guard let start = TimeUtil.minutes(window.start),
              let end = TimeUtil.minutes(window.end) else { return false }
        return nowMinutes >= start && nowMinutes < end
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("NOW / NEXT")
                .font(.system(size: 11, weight: .semibold))
                .tracking(1)
                .foregroundStyle(Theme.muted)

            if let current {
                Text(current.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.text)
                Text("\(current.start) – \(current.end)" + (current.note.map { " · \($0)" } ?? ""))
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            } else if inFreeWindow, let window = record.freeWindow {
                Text("Free window — flexible time")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.text)
                Text("\(window.start) – \(window.end) · " + (window.suggestions?.map(\.title).joined(separator: ", ") ?? "optional time"))
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            } else {
                Text("Nothing scheduled right now")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.text)
            }

            HStack(spacing: 6) {
                Text("Next:")
                    .foregroundStyle(Theme.muted)
                if let next {
                    Text(next.title)
                        .foregroundStyle(Theme.text)
                        .fontWeight(.semibold)
                    Text("\(next.start) – \(next.end)")
                        .foregroundStyle(Theme.muted)
                } else {
                    Text("end of day")
                        .foregroundStyle(Theme.text)
                        .fontWeight(.semibold)
                }
            }
            .font(.footnote)
        }
        .card()
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Theme.accent)
                .frame(width: 3)
                .clipShape(RoundedRectangle(cornerRadius: 2))
        }
    }
}
