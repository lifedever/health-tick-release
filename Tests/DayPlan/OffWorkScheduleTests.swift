import CoreGraphics
import SQLite3
import XCTest
@testable import HealthTick

final class OffWorkScheduleTests: XCTestCase {
    private func time(_ hour: Int, _ minute: Int, day: Int = 12) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 1, day: day,
                                                   hour: hour, minute: minute))!
    }

    private var enabled: AppConfig {
        var config = AppConfig()
        config.workDays = Set(1...7)
        config.workHoursEnabled = true
        config.offWorkSummaryEnabled = true
        config.offWorkDurationMinutes = 8 * 60 + 17
        return config
    }

    private func temporaryPath() throws -> String {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: dir) }
        return dir.appendingPathComponent("data.db").path
    }

    func testFirstEligibleInputIgnoresIdleStartupAndOldEvents() {
        let now = time(9, 0)
        let start = now.addingTimeInterval(-10)
        XCTAssertNil(WorkInput.firstActivity(since: start, now: now) { _ in 30 })
        XCTAssertNil(WorkInput.firstActivity(since: start, now: now) { _ in 0 })
        let burst = WorkInput.firstActivity(since: start, now: now, eventAge: 0.3) { _ in 0.01 }
        XCTAssertEqual(burst, now.addingTimeInterval(-0.3))
        for event in [CGEventType.keyDown, .flagsChanged, .mouseMoved, .leftMouseDown, .rightMouseDown,
                      .otherMouseDown, .scrollWheel, .leftMouseDragged] {
            let input = WorkInput.firstActivity(since: start, now: now) { $0 == event ? 0.25 : .infinity }
            XCTAssertEqual(input, now.addingTimeInterval(-0.25))
        }
        let input = WorkInput.firstActivity(since: start, now: now) {
            switch $0 {
            case .keyDown: return 0.4
            case .mouseMoved: return 0.1
            default: return 11
            }
        }
        XCTAssertEqual(input, now.addingTimeInterval(-0.4))
    }

    func testNoInputNoReminderAndNoPreviousDayCarryover() {
        let db = Database(path: ":memory:")
        var schedule = OffWorkSchedule(db: db, now: time(7, 0))
        schedule.recordInput(at: time(22, 15, day: 11))
        schedule.recordInput(at: time(6, 59))
        schedule.recordInput(at: time(0, 0, day: 13))
        XCTAssertNil(schedule.todayStart)
        XCTAssertNil(schedule.claimDueReminder(at: time(18, 0), config: enabled))
        XCTAssertNil(db.workCheckIn(on: time(9, 0)))
    }

    func testRestartKeepsFirstInputAndDeduplicatesReminderEvenAfterDurationChange() throws {
        let path = try temporaryPath()
        let start = time(9, 52).addingTimeInterval(13.25)
        let due = time(18, 9).addingTimeInterval(13.25)
        do {
            let db = Database(path: path)
            db.saveConfig(enabled)
            var schedule = OffWorkSchedule(db: db, now: time(8, 30))
            schedule.recordInput(at: start)
            schedule.recordInput(at: time(10, 0))
            XCTAssertEqual(db.recordWorkCheckIn(at: time(11, 0))?.start, start)
            XCTAssertEqual(db.totalCount(), 0)
        }
        do {
            let db = Database(path: path)
            let config = db.loadConfig()
            XCTAssertEqual(config.offWorkDurationMinutes, 497)
            var schedule = OffWorkSchedule(db: db, now: time(12, 0))
            XCTAssertEqual(schedule.todayStart, start)
            XCTAssertEqual(schedule.nextReminder(config: config)?.deadline, due)
            XCTAssertNil(schedule.claimDueReminder(at: time(18, 0), config: config))
            XCTAssertNil(schedule.claimDueReminder(at: due.addingTimeInterval(-0.1), config: config))
            XCTAssertEqual(schedule.claimDueReminder(at: due, config: config), start)
            XCTAssertNil(schedule.claimDueReminder(at: due, config: config))
            XCTAssertFalse(db.claimOffWorkReminder(for: start))
        }
        let db = Database(path: path)
        var config = db.loadConfig()
        config.offWorkDurationMinutes += 60
        var restarted = OffWorkSchedule(db: db, now: time(18, 12))
        XCTAssertEqual(restarted.todayStart, start)
        XCTAssertNil(restarted.claimDueReminder(at: time(19, 20), config: config))
    }

    func testDurationEditsDoNotChangePlanOrBreakTiming() {
        let db = Database(path: ":memory:")
        var config = enabled
        let originalWindows = config.planWindows
        let originalRhythm = config.defaultRhythm
        var schedule = OffWorkSchedule(db: db, now: time(7, 0))
        schedule.recordInput(at: time(8, 40))
        XCTAssertEqual(schedule.nextReminder(config: config)?.deadline, time(16, 57))
        config.offWorkDurationMinutes = 1
        XCTAssertEqual(schedule.nextReminder(config: config)?.deadline, time(8, 41))
        XCTAssertEqual(config.planWindows, originalWindows)
        XCTAssertEqual(config.defaultRhythm, originalRhythm)
        for invalid in [0, -1, 1440, Int.max] {
            config.offWorkDurationMinutes = invalid
            XCTAssertNil(schedule.nextReminder(config: config))
        }
    }

    func testBothSwitchesAndWorkdayAreRequiredForPresentation() {
        let db = Database(path: ":memory:")
        var config = enabled
        var schedule = OffWorkSchedule(db: db, now: time(7, 0))
        let start = time(8, 0)
        schedule.recordInput(at: start)
        config.workHoursEnabled = false
        XCTAssertNil(schedule.nextReminder(config: config))
        config.workHoursEnabled = true
        config.offWorkSummaryEnabled = false
        XCTAssertNil(schedule.nextReminder(config: config))
        config.offWorkSummaryEnabled = true
        config.holidaySyncEnabled = true
        config.holidayCalendar[AppConfig.dateKey(for: start)] = false
        XCTAssertNil(schedule.claimDueReminder(at: time(18, 0), config: config))
        XCTAssertEqual(db.workCheckIn(on: start)?.start, start)
        config.holidayCalendar[AppConfig.dateKey(for: start)] = true
        XCTAssertEqual(schedule.claimDueReminder(at: time(18, 0), config: config), start)
    }

    func testWakeCatchesDeadlineButLateLaunchDoesNotReplay() {
        let db = Database(path: ":memory:")
        var running = OffWorkSchedule(db: db, now: time(8, 0))
        running.recordInput(at: time(8, 3))
        var lateLaunch = OffWorkSchedule(db: db, now: time(17, 0))
        XCTAssertNil(lateLaunch.claimDueReminder(at: time(17, 1), config: enabled))
        XCTAssertEqual(running.claimDueReminder(at: time(17, 1), config: enabled), time(8, 3))
    }

    func testOvernightReminderAndNextDayCheckInAreIndependent() {
        let db = Database(path: ":memory:")
        let start = time(22, 11)
        let tomorrow = time(0, 0, day: 13)
        var day = OffWorkSchedule(db: db, now: time(21, 0))
        day.recordInput(at: start)
        var next = OffWorkSchedule(db: db, now: tomorrow, enabledAt: day.enabledAt)
        XCTAssertNil(next.todayStart)
        next.recordInput(at: tomorrow)
        XCTAssertEqual(next.todayStart, tomorrow)
        XCTAssertEqual(next.claimDueReminder(at: time(6, 28, day: 13), config: enabled), start)
        XCTAssertEqual(next.claimDueReminder(at: time(8, 17, day: 13), config: enabled), tomorrow)
        db.resetConfig()
        XCTAssertEqual(db.workCheckIn(on: start)?.start, start)
        db.resetAllData()
        XCTAssertNil(db.workCheckIn(on: start))
        XCTAssertNil(db.workCheckIn(on: tomorrow))
    }

    func testExistingDatabaseGainsCheckInsAndUsesPriorHours() throws {
        let path = try temporaryPath()
        var old: OpaquePointer?
        XCTAssertEqual(sqlite3_open(path, &old), SQLITE_OK)
        let seed = """
            CREATE TABLE config (key TEXT PRIMARY KEY, value TEXT NOT NULL);
            INSERT INTO config VALUES ('work_hours_enabled','1'), ('off_work_summary_enabled','1'),
                                      ('work_start_time','22:03'), ('work_end_time','06:15');
            """
        XCTAssertEqual(sqlite3_exec(old, seed, nil, nil, nil), SQLITE_OK)
        XCTAssertEqual(sqlite3_close(old), SQLITE_OK)
        let db = Database(path: path)
        XCTAssertTrue(db.loadConfig().tracksWorkStart)
        XCTAssertEqual(db.loadConfig().offWorkDurationMinutes, 492)
        XCTAssertEqual(db.recordWorkCheckIn(at: time(22, 4))?.start, time(22, 4))
        XCTAssertEqual(db.loadConfig().workStartTime, "22:03")
    }

    func testImportValidatesDurationAndCheckInsStayLocal() throws {
        let db = Database(path: try temporaryPath())
        XCTAssertFalse(db.loadConfig().tracksWorkStart)
        _ = try db.importData(["version": 1, "config": ["off_work_duration_minutes": "0"]], includeConfig: true)
        XCTAssertEqual(db.loadConfig().offWorkDurationMinutes, 1)
        db.saveConfig(enabled)
        XCTAssertNotNil(db.recordWorkCheckIn(at: time(9, 0)))
        let export = db.exportAllData()
        XCTAssertNil(export["work_checkins"])
        let config = try XCTUnwrap(export["config"] as? [String: String])
        XCTAssertEqual(config["off_work_duration_minutes"], "497")
    }
}
