import Foundation

struct WorkCheckIn: Equatable {
    let start: Date
    let reminded: Bool
}

/// Work starts are local calendar days. Durations are elapsed minutes, independent
/// of the focus timer, its quiet periods and the fixed hours of the day plan.
struct OffWorkSchedule {
    static let durationRange = 1...1439

    private let db: Database
    let day: DateInterval
    let enabledAt: Date
    private(set) var todayStart: Date?
    private var pending: [Date] = []

    init(db: Database, now: Date, enabledAt: Date? = nil) {
        self.db = db
        self.enabledAt = enabledAt ?? now
        day = Calendar.current.dateInterval(of: .day, for: now)!
        // A late check-in can still have a reminder due after midnight.
        let previous = db.workCheckIn(on: day.start.addingTimeInterval(-1))
        let today = db.workCheckIn(on: now)
        todayStart = today?.start
        pending = [previous, today].compactMap { $0 }.filter { !$0.reminded }.map(\.start)
    }

    mutating func recordInput(at date: Date) {
        guard todayStart == nil, date >= enabledAt, date >= day.start, date < day.end,
              let checkIn = db.recordWorkCheckIn(at: date) else { return }
        todayStart = checkIn.start
        if !checkIn.reminded { pending.append(checkIn.start) }
    }

    static func deadline(from start: Date, minutes: Int) -> Date {
        start.addingTimeInterval(TimeInterval(minutes) * 60)
    }

    func nextReminder(config: AppConfig) -> (start: Date, deadline: Date)? {
        guard config.tracksWorkStart, Self.durationRange.contains(config.offWorkDurationMinutes) else { return nil }
        for start in pending {
            let deadline = Self.deadline(from: start, minutes: config.offWorkDurationMinutes)
            // Do not replay stale reminders on launch. A wake during the same run
            // still catches a missed deadline on its due date.
            if deadline >= enabledAt, deadline >= day.start, config.isWorkDay(at: start) {
                return (start, deadline)
            }
        }
        return nil
    }

    mutating func claimDueReminder(at now: Date, config: AppConfig) -> Date? {
        guard let next = nextReminder(config: config), now >= next.deadline, now < day.end else { return nil }
        if db.claimOffWorkReminder(for: next.start) {
            pending.removeAll { $0 == next.start }
            return next.start
        }
        if db.workCheckIn(on: next.start)?.reminded == true {
            pending.removeAll { $0 == next.start }
        }
        return nil
    }
}
