import SwiftUI

struct PrayerBar: View {
    let record: DayRecord
    let nowHHMM: String
    var tomorrowFajr: String?

    private var nowMinutes: Int { TimeUtil.minutes(nowHHMM) ?? -1 }

    /// The next prayer still to come today (or tomorrow's Fajr once all are past).
    private var nextKey: String? {
        let upcoming = record.prayerTimes.ordered.filter {
            guard let m = TimeUtil.minutes($0.time) else { return false }
            return m >= nowMinutes
        }
        return upcoming.first?.key
    }

    private var allPast: Bool {
        record.prayerTimes.ordered.allSatisfy {
            guard let m = TimeUtil.minutes($0.time) else { return true }
            return m < nowMinutes
        }
    }

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
            ForEach(record.prayerTimes.ordered) { entry in
                let minutes = TimeUtil.minutes(entry.time) ?? 0
                let isNext = entry.key == nextKey
                let isPast = minutes < nowMinutes

                VStack(spacing: 2) {
                    Text(entry.label)
                        .font(.system(size: 10, weight: .medium))
                        .tracking(0.8)
                        .foregroundStyle(Theme.muted)
                    Text(entry.time)
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(isNext ? Theme.accent : (isPast ? Theme.muted : Theme.text))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Theme.panel)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isNext ? Theme.accent : Theme.line, lineWidth: isNext ? 1.5 : 1)
                )
            }

            if allPast, let tomorrowFajr {
                VStack(spacing: 2) {
                    Text("Next Fajr")
                        .font(.system(size: 10, weight: .medium))
                        .tracking(0.8)
                        .foregroundStyle(Theme.muted)
                    Text(tomorrowFajr)
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Theme.accent)
                    Text("tomorrow")
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Theme.panel)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.accent, lineWidth: 1.5)
                )
            }
        }
    }
}
