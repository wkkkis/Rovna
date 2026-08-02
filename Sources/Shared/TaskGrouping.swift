import Foundation

// Sectioning for the notebook page: newest first, bucketed by when the
// line was written. Grouping uses `createdAt` rather than `updatedAt`
// because an open task has no completion date - grouping by that would
// leave most of the notebook homeless.

struct TaskSection: Identifiable {
    let id: String
    let title: String
    let tasks: [DictationTask]
}

/// Time shown at the end of a row: "14:32". The section header already
/// carries the day, so the row only needs the clock.
func taskTimeLabel(for date: Date,
                   calendar: Calendar = .current,
                   locale: Locale = .current) -> String {
    let formatter = DateFormatter()
    formatter.calendar = calendar
    formatter.timeZone = calendar.timeZone
    formatter.locale = locale
    formatter.setLocalizedDateFormatFromTemplate("Hm")
    return formatter.string(from: date)
}

/// Day header for anything older than a week: "18 July", plus the year
/// once it stops being the current one.
private func dayLabel(for date: Date,
                      now: Date,
                      calendar: Calendar,
                      locale: Locale) -> String {
    let formatter = DateFormatter()
    formatter.calendar = calendar
    formatter.timeZone = calendar.timeZone
    formatter.locale = locale
    let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
    formatter.setLocalizedDateFormatFromTemplate(sameYear ? "dMMMM" : "dMMMMyyyy")
    return formatter.string(from: date)
}

/// Today -> Yesterday -> the rest of the last week -> one section per
/// day. Sections and the rows inside them are newest first.
func groupedTaskSections(_ tasks: [DictationTask],
                         now: Date = Date(),
                         calendar: Calendar = .current,
                         locale: Locale = .current) -> [TaskSection] {
    let today = calendar.startOfDay(for: now)
    let sorted = tasks.sorted { $0.createdAt > $1.createdAt }

    // Keyed buckets, plus a parallel list to keep first-seen order -
    // which is already newest-first because the input is sorted.
    var order: [String] = []
    var buckets: [String: [DictationTask]] = [:]
    var titles: [String: String] = [:]

    for task in sorted {
        let day = calendar.startOfDay(for: task.createdAt)
        let distance = calendar.dateComponents([.day], from: day, to: today).day ?? 0

        let key: String
        let title: String
        switch distance {
        case ..<0, 0:
            // Anything stamped in the future belongs with today rather
            // than creating a stray section above it.
            key = "today"
            title = t("Сегодня", "Today")
        case 1:
            key = "yesterday"
            title = t("Вчера", "Yesterday")
        case 2...7:
            key = "week"
            title = t("За 7 дней", "Last 7 days")
        default:
            key = "day-\(Int(day.timeIntervalSince1970))"
            title = dayLabel(for: day, now: now, calendar: calendar, locale: locale)
        }

        if buckets[key] == nil {
            buckets[key] = []
            titles[key] = title
            order.append(key)
        }
        buckets[key]?.append(task)
    }

    return order.map { key in
        TaskSection(id: key, title: titles[key] ?? "", tasks: buckets[key] ?? [])
    }
}
