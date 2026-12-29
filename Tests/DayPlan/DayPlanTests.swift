import XCTest
@testable import HealthTick

final class DayPlanTests: XCTestCase {
    private let window = 780..<1020
    private let timing = Rhythm(workMinutes: 30, breakSeconds: 600)

    private func date(_ minute: Int) -> Date {
        Calendar.current.date(bySettingHour: 13, minute: minute, second: 0, of: Date())!
    }

    func testDeleteOnlyOneBlockAndReload() throws {
        let db = Database(path: ":memory:")
        var config = db.loadConfig()
        config.workDays = Set(1...7)
        config.workHoursEnabled = true
        config.workStartTime = "13:00"
        config.workEndTime = "17:00"
        // New and upgraded configs both follow the timeline without an opt-in.
        XCTAssertNotNil(config.planSlot(at: date(0)))
        for index in [0, 1] {
            var period = DayPlan.Period(rhythm: timing)
            var expected = period.layout(in: span, defaults: timing)
            let removed = expected.remove(at: index)
            period.delete(removed, in: span, defaults: timing)
            config.dayPlan.periods[780] = period
            db.saveConfig(config)
            let loaded = db.loadConfig()
            XCTAssertEqual(loaded.dayPlan.periods[780]?.layout(in: span, defaults: timing), expected)
            let start = try XCTUnwrap(loaded.planSlot(at: date(0)))
            let half = try XCTUnwrap(loaded.planSlot(at: date(30)))
            XCTAssertEqual(start.until, date(30))
            XCTAssertEqual(half.until, date(40))
            XCTAssertEqual(start.block?.work, index == 0 ? nil : true)
            XCTAssertEqual(half.block?.work, index == 1 ? nil : false)
            XCTAssertNil(start.nextBreak)
            XCTAssertEqual(loaded.planSlot(at: date(40))?.block?.work, true)
        }
    }

    private var span: Range<Int> { (window.lowerBound * 60)..<(window.upperBound * 60) }
    private typealias Period = DayPlan.Period

    private func afternoon() -> AppConfig {
        var config = AppConfig()
        config.workDays = Set(1...7)
        config.workHoursEnabled = true
        config.workStartTime = "13:00"
        config.workEndTime = "17:00"
        config.workMinutes = timing.workMinutes
        config.breakSeconds = timing.breakSeconds
        return config
    }

    func testTimingChangeKeepsDeletedGapButRebuildsBothSides() throws {
        var config = afternoon()
        var period = Period()
        let blocks = period.layout(in: span, defaults: timing)
        period.delete(blocks[4], in: span, defaults: timing)
        config.dayPlan.periods[780] = period
        let db = Database(path: ":memory:")
        db.saveConfig(config)
        config = db.loadConfig()
        config.workMinutes = 20
        config.breakSeconds = 300
        db.saveConfig(config)
        let loaded = db.loadConfig()
        let slots = try XCTUnwrap(loaded.dayPlan.periods[780]).layout(in: span, defaults: loaded.defaultRhythm)
        XCTAssertEqual(slots.first?.duration, 1200)
        XCTAssertEqual(loaded.planSlot(at: date(20))?.block?.duration, 300)
        XCTAssertFalse(slots.contains { $0.start < blocks[4].end && $0.end > blocks[4].start })
        XCTAssertTrue(slots.contains { $0.start >= blocks[4].end && $0.work && $0.duration == 1200 })
    }

    func testTimingChangePreservesEditedWorkAndRebuildsItsBreak() throws {
        var config = afternoon()
        var period = Period()
        var items = period.layout(in: span, defaults: timing)
        Period.resize(&items, index: 4, seconds: 35 * 60, span: span)
        period.update(items, at: 4, in: span, defaults: timing)
        config.dayPlan.periods[780] = period
        let db = Database(path: ":memory:")
        db.saveConfig(config)
        config = db.loadConfig()
        config.workMinutes = 20
        config.breakSeconds = 420
        let blocks = try XCTUnwrap(config.dayPlan.periods[780]?.blocks)
        let i = try XCTUnwrap(blocks.firstIndex { $0.start == items[4].start })
        XCTAssertEqual(blocks[i].end, items[4].end)
        XCTAssertEqual(blocks[i + 1].start, items[4].end)
        XCTAssertEqual(blocks[i + 1].duration, 420)
        XCTAssertEqual(blocks[i + 1].round, blocks[i].round)
        XCTAssertEqual(blocks[i + 2].duration, 1200)
        XCTAssertEqual(blocks.first?.duration, 1200)
    }

    func testInsertedRestSurvivesRepeatedChangesAndShortensNeighbour() throws {
        var config = afternoon()
        var period = Period()
        let rest = period.layout(in: span, defaults: timing)[1]
        period.delete(rest, in: span, defaults: timing)
        period.add(work: false, in: rest.start..<rest.end, span: span, defaults: timing)
        config.dayPlan.periods[780] = period
        config.workMinutes = 70
        config.workMinutes = 25
        config.breakSeconds = 300
        XCTAssertEqual(config.planSlot(at: date(30))?.block?.duration, 600)
        let work = try XCTUnwrap(config.planSlot(at: date(29))?.block)
        XCTAssertTrue(work.work)
        XCTAssertEqual(work.start, span.lowerBound + 5 * 60)
        XCTAssertEqual(work.end, rest.start)
        XCTAssertEqual(config.planSlot(at: date(40))?.block?.duration, 1500)
    }

    func testPartialReclaimKeepsRemainingDeletedTime() throws {
        var config = afternoon()
        var period = Period()
        let rest = period.layout(in: span, defaults: timing)[1]
        period.delete(rest, in: span, defaults: timing)
        var items = period.layout(in: span, defaults: timing)
        Period.resize(&items, index: 0, seconds: 34 * 60, span: span)
        period.update(items, at: 0, in: span, defaults: timing)
        config.dayPlan.periods[780] = period
        config.workMinutes = 2
        config.breakSeconds = 60
        XCTAssertEqual(config.planSlot(at: date(0))?.until, date(34))
        XCTAssertNil(config.planSlot(at: date(34))?.block)
        XCTAssertEqual(config.planSlot(at: date(34))?.until, date(40))
        XCTAssertEqual(config.planSlot(at: date(40))?.block?.duration, 120)
    }

    func testMovedBlockStaysPutButPushedNeighbourFollowsDefaults() throws {
        var config = afternoon()
        var period = Period()
        let initial = period.layout(in: span, defaults: timing)
        period.delete(initial[4], in: span, defaults: timing)
        var items = period.layout(in: span, defaults: timing)
        Period.move(&items, index: 0, delta: 5 * 60, span: span)
        period.update(items, at: 0, in: span, defaults: timing)
        config.dayPlan.periods[780] = period
        config.breakSeconds = 120
        XCTAssertEqual(config.planSlot(at: date(5))?.block, items[0])
        XCTAssertEqual(config.planSlot(at: date(35))?.block?.duration, 120)
        let blocks = try XCTUnwrap(config.dayPlan.periods[780]?.blocks)
        XCTAssertFalse(blocks.contains { $0.start < initial[4].end && $0.end > initial[4].start + 300 })
    }

    func testLegacySnapshotProtectsEditsAndMissingBreakOnFirstChange() throws {
        var config = afternoon()
        var original = Period().layout(in: span, defaults: timing)
        Period.resize(&original, index: 4, seconds: 35 * 60, span: span)
        original.remove(at: 1)
        config.dayPlan.periods[780] = Period(blocks: original, hasDeletions: true)
        let db = Database(path: ":memory:")
        db.saveConfig(config)
        config = db.loadConfig()
        config.workMinutes = 10
        config.breakSeconds = 120
        let blocks = try XCTUnwrap(config.dayPlan.periods[780]?.blocks)
        XCTAssertTrue(blocks.contains { $0.start == original[3].start && $0.end == original[3].end })
        XCTAssertNil(config.planSlot(at: date(30))?.block)
        XCTAssertEqual(config.planSlot(at: date(30))?.until, date(40))
        XCTAssertEqual(config.planSlot(at: date(40))?.block?.duration, 600)
        XCTAssertEqual(config.planSlot(at: date(50))?.block?.duration, 120)
    }

    func testGapInsertionKeepsNeighboursAndSurvivesReload() throws {
        var period = Period()
        let before = period.layout(in: span, defaults: timing)
        period.delete(before[0], in: span, defaults: timing)
        let gap = try XCTUnwrap(Period.gap(at: 790 * 60, in: period.blocks!, span: span))
        period.add(work: true, in: gap, span: span, defaults: timing)
        XCTAssertEqual(period.blocks, before)
        period.add(work: true, in: gap, span: span, defaults: timing)
        XCTAssertEqual(period.blocks, before)

        period.delete(before[1], in: span, defaults: timing)
        period.add(work: true, in: before[1].start..<before[1].end, span: span, defaults: timing)
        XCTAssertEqual(period.blocks?[1].work, true)
        XCTAssertEqual(period.blocks?[2], before[2])
        let plan = DayPlan(periods: [780: period])
        let json = try JSONEncoder().encode(plan)
        XCTAssertEqual(DayPlan.decode(String(decoding: json, as: UTF8.self)), plan)
    }

    func testAddBreakAfterWorkRejoinsRoundAndRestoresReminder() throws {
        var period = Period(rhythm: timing)
        let original = period.layout(in: span, defaults: timing)
        let rest = original[1]
        period.delete(rest, in: span, defaults: timing)
        let gap = try XCTUnwrap(Period.gap(at: rest.start, in: period.blocks!, span: span))
        period.add(work: false, in: gap, span: span, defaults: timing)
        XCTAssertEqual(period.blocks, original)

        let db = Database(path: ":memory:")
        var config = db.loadConfig()
        config.workDays = Set(1...7)
        config.workHoursEnabled = true
        config.workStartTime = "13:00"
        config.workEndTime = "17:00"
        config.dayPlan.periods[780] = period
        db.saveConfig(config)
        let saved = db.loadConfig()
        XCTAssertEqual(saved.planSlot(at: date(0))?.nextBreak, 600)
        XCTAssertEqual(saved.planSlot(at: date(30))?.block, rest)
        XCTAssertEqual(saved.planSlot(at: date(40))?.block, original[2])
    }

    func testAllWorkdaysShareTheFullTimeline() throws {
        var config = AppConfig()
        XCTAssertEqual(config.planWindows, [0..<1440])
        config.workDays = Set(1...7)
        config.workHoursEnabled = true
        config.workStartTime = "09:00"
        config.workEndTime = "18:00"
        let first = try XCTUnwrap(Calendar.current.date(byAdding: .day, value: 1, to: date(0)))
        let second = try XCTUnwrap(Calendar.current.date(byAdding: .day, value: 1, to: first))
        let weekday = Calendar.current.component(.weekday, from: first)
        config.quietHours = [.init(start: "13:00", end: "14:00", weekdays: [weekday])]
        let windows = config.planWindows
        XCTAssertEqual(windows, [540..<1080])
        config.dayPlan.periods[540] = Period(rhythm: timing)
        XCTAssertNil(config.planSlot(at: first))
        XCTAssertEqual(config.planSlot(at: second)?.block?.duration, 1800)
        XCTAssertEqual(config.planSlot(at: date(0))?.block?.duration, 1800)
        config.workDays = []
        XCTAssertNil(config.planSlot(at: second))
        XCTAssertEqual(config.planWindows, windows)
    }

    func testOnlyHoursAndQuietPeriodsInterruptTheTimeline() {
        var config = AppConfig()
        config.workHoursEnabled = true
        config.workEndTime = "17:00"
        config.quietHours = [.init(start: "12:00", end: "13:00")]
        XCTAssertEqual(config.planWindows, [540..<720, 780..<1020])
        config.quietHours = [.init(start: "09:00", end: "17:00")]
        XCTAssertTrue(config.planWindows.isEmpty)
        config.workStartTime = "22:00"
        config.workEndTime = "06:00"
        config.quietHours = [.init(start: "23:30", end: "00:30")]
        XCTAssertEqual(config.planWindows, [1320..<1410, 30..<360])
    }

    func testAxisUsesWorkHoursIncludingQuietTimeAtBothEnds() {
        var config = AppConfig()
        config.workStartTime = "08:37"
        config.workEndTime = "17:12"
        config.quietHours = [.init(start: "08:30", end: "09:00"), .init(start: "17:00", end: "18:00")]
        XCTAssertEqual(config.planHours, [0..<1440])
        config.workHoursEnabled = true
        XCTAssertEqual(config.planWindows, [540..<1020])
        let axis = PlanAxis(hours: config.planHours, availableWidth: 580)
        XCTAssertEqual(axis.minutes, 515)
        XCTAssertEqual(axis.x(517 * 60), 0)
        XCTAssertEqual(axis.x(1032 * 60), axis.width)
        XCTAssertEqual(axis.second(at: axis.x(780 * 60)), 780 * 60)
        config.workEndTime = "09:37"
        let short = PlanAxis(hours: config.planHours, availableWidth: 580)
        XCTAssertEqual(short.width, 580)
        XCTAssertEqual(short.second(at: 290), 547 * 60)
    }

    func testOvernightAxisMapsBothSidesOfMidnight() {
        var config = AppConfig()
        config.workHoursEnabled = true
        config.workStartTime = "22:00"
        config.workEndTime = "06:00"
        let axis = PlanAxis(hours: config.planHours, availableWidth: 580)
        XCTAssertEqual(axis.minutes, 480)
        XCTAssertEqual(axis.x(22 * 3600), 0)
        XCTAssertEqual(axis.x(86400), axis.x(0))
        XCTAssertEqual(axis.x(6 * 3600), axis.width)
        for minute in [1320, 1439, 0, 1, 359] {
            XCTAssertEqual(axis.second(at: axis.x(minute * 60)), minute * 60)
        }
    }

    func testRoundCanCrossFormerAfternoonBoundary() throws {
        var config = AppConfig()
        config.workDays = Set(1...7)
        config.workHoursEnabled = true
        let day = 540 * 60..<1080 * 60
        let before = try XCTUnwrap(config.planSlot(at: date(0))?.block)
        XCTAssertEqual(before.start, 726 * 60)
        XCTAssertEqual(before.end, 786 * 60)
        var blocks = Period().layout(in: day, defaults: config.defaultRhythm)
        let i = try XCTUnwrap(blocks.firstIndex(of: before))
        Period.resize(&blocks, index: i, seconds: 49 * 60, span: day)
        XCTAssertEqual(blocks[i + 1].start, 775 * 60)
        XCTAssertEqual(blocks[i + 1].end, 788 * 60)
        config.dayPlan.periods[540] = Period(blocks: blocks)
        XCTAssertEqual(config.planSlot(at: date(0))?.block, blocks[i + 1])
        XCTAssertEqual(config.planSlot(at: date(8))?.block, blocks[i + 2])
        let data = try JSONEncoder().encode(config.dayPlan)
        XCTAssertEqual(DayPlan.decode(String(decoding: data, as: UTF8.self), config: config), config.dayPlan)
    }

    func testOlderMorningAndAfternoonEditsKeepTimesAndGaps() throws {
        let json = """
        {"periods":{
          "540":{"hasDeletions":false,"rhythm":{"workMinutes":30,"breakSeconds":600}},
          "780":{"hasDeletions":true,"blocks":[{"round":0,"work":false,"start":48600,"end":49200}]}
        }}
        """
        var config = AppConfig()
        config.workDays = Set(1...7)
        config.workHoursEnabled = true
        config.dayPlan = try XCTUnwrap(DayPlan.decode(json, config: config))
        let morning = Period().layout(in: 540 * 60..<780 * 60, defaults: timing)
        let period = try XCTUnwrap(config.dayPlan.periods[540])
        XCTAssertTrue(period.hasDeletions)
        XCTAssertEqual(period.blocks?.dropLast(), morning[...])
        XCTAssertEqual(period.blocks?.last?.round, 6)
        XCTAssertNil(config.dayPlan.periods[780])
        let db = Database(path: ":memory:")
        db.saveConfig(config)
        let loaded = db.loadConfig()
        XCTAssertEqual(loaded.dayPlan, config.dayPlan)
        XCTAssertNil(loaded.planSlot(at: date(0))?.block)
        XCTAssertEqual(loaded.planSlot(at: date(0))?.until, date(30))
        XCTAssertEqual(loaded.planSlot(at: date(30))?.block?.work, false)
    }

    func testStandaloneBreakInEmptyWindow() throws {
        var period = Period(blocks: [])
        period.add(work: false, in: span, span: span, defaults: timing)
        let block = try XCTUnwrap(period.blocks?.first)
        XCTAssertFalse(block.work)
        XCTAssertEqual(block.duration, span.count)
        XCTAssertEqual(period.blocks?.count, 1)
    }

    func testSharedEdgeFromBothSides() {
        let initial = Period().layout(in: span, defaults: timing)
        var items = initial
        Period.resize(&items, index: 1, seconds: 25 * 60, span: span)
        XCTAssertEqual(items[1].end, initial[1].end + 15 * 60)
        XCTAssertEqual(items[2].start, items[1].end)
        XCTAssertEqual(items[2].duration, 15 * 60)
        XCTAssertEqual(items[2].end, initial[2].end)
        XCTAssertEqual(items[3...], initial[3...])
        Period.resize(&items, index: 2, seconds: 35 * 60, span: span, left: true)
        XCTAssertEqual(items[1].duration, 5 * 60)
        XCTAssertEqual(items[1].start, initial[1].start)
        XCTAssertEqual(items[1].end, items[2].start)
        XCTAssertEqual(items[2].end, initial[2].end)
        Period.resize(&items, index: 1, seconds: 5000, span: span)
        XCTAssertEqual(items[2].duration, 60)
        XCTAssertEqual(items[2].end, initial[2].end)
    }

    func testMoveInBothDirectionsStopsAtWindowAndPreservesDuration() {
        var blocks = Period().layout(in: span, defaults: timing)
        blocks.remove(at: 4)
        let durations = blocks.map(\.duration)
        let last = blocks.last
        Period.move(&blocks, index: 1, delta: 300, span: span)
        XCTAssertEqual(blocks[1].start, span.lowerBound + 35 * 60)
        XCTAssertEqual(blocks[1].end, blocks[2].start)
        XCTAssertEqual(blocks.last, last)
        Period.move(&blocks, index: 1, delta: -3600, span: span)
        XCTAssertEqual(blocks[0].start, span.lowerBound)
        XCTAssertEqual(blocks[1].start, blocks[0].end)
        Period.move(&blocks, index: 1, delta: 86400, span: span)
        XCTAssertEqual(blocks.last?.end, span.upperBound)
        XCTAssertEqual(blocks.map(\.duration), durations)
        for (left, right) in zip(blocks, blocks.dropFirst()) {
            XCTAssertLessThanOrEqual(left.end, right.start)
        }
    }

    func testLongDurationsAndUnfilledTail() throws {
        let long = Rhythm(workMinutes: 150, breakSeconds: 1800)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let db = Database(path: directory.appendingPathComponent("data.db").path)
        _ = try db.importData(["version": 1, "config": ["work_minutes": "150", "break_seconds": "1800"]], includeConfig: true)
        let config = db.loadConfig()
        XCTAssertEqual(config.defaultRhythm, long)
        var period = Period()
        let items = period.layout(in: span, defaults: long)
        XCTAssertEqual(items.map(\.duration), [9000, 1800])
        let tail = try XCTUnwrap(Period.gap(at: 990 * 60, in: items, span: span))
        XCTAssertEqual(tail.count, 3600)
        period.add(work: true, in: tail, span: span, defaults: long)
        XCTAssertEqual(period.blocks?.last?.end, span.upperBound)
        let json = try JSONEncoder().encode(DayPlan(periods: [780: period]))
        XCTAssertEqual(DayPlan.decode(String(decoding: json, as: UTF8.self))?.periods[780], period)
    }

    func testAddAfterDeletingEverythingAndRefillShortGap() throws {
        var period = Period(blocks: [])
        XCTAssertNil(Period.gap(at: span.upperBound, in: [], span: span))
        period.add(work: true, in: span, span: span, defaults: timing)
        XCTAssertEqual(period.blocks?.map(\.duration), [span.count])
        let small = Rhythm(workMinutes: 30, breakSeconds: 20)
        period = Period()
        let pause = period.layout(in: span, defaults: small)[1]
        period.delete(pause, in: span, defaults: small)
        period.add(work: true, in: pause.start..<pause.end, span: span, defaults: small)
        let restored = try JSONEncoder().encode(DayPlan(periods: [780: period]))
        XCTAssertEqual(DayPlan.decode(String(decoding: restored, as: UTF8.self))?.periods[780], period)
    }

    func testLongBlocksCanGrowIntoAvailableTime() throws {
        let long = Rhythm(workMinutes: 125, breakSeconds: 1200)
        var items = Period().layout(in: span, defaults: long)
        Period.resize(&items, index: 1, seconds: 2400, span: span)
        XCTAssertEqual(items[1].duration, 2400)
        Period.resize(&items, index: 0, seconds: 140 * 60, span: span)
        XCTAssertEqual(items[0].duration, 140 * 60)
        XCTAssertEqual(items[0].end, items[1].start)
        let plan = DayPlan(periods: [780: Period(rhythm: long, blocks: items)])
        let data = try JSONEncoder().encode(plan)
        XCTAssertEqual(DayPlan.decode(String(decoding: data, as: UTF8.self)), plan)
    }

    func testReadOldSplitWithDeletedWork() throws {
        let old = """
        {"enabled":false,"periods":{"780":{"boundary":900,"groups":[
          {"hasDeletions":true,"blocks":[{"round":0,"work":false,"start":48600,"end":49200}]},
          {"hasDeletions":false,"rhythm":{"workMinutes":25,"breakSeconds":300}}
        ]}}}
        """
        var config = AppConfig()
        config.workHoursEnabled = true
        config.workStartTime = "13:00"
        config.workEndTime = "17:00"
        let plan = try XCTUnwrap(DayPlan.decode(old, config: config))
        let blocks = try XCTUnwrap(plan.periods[780]?.blocks)
        XCTAssertEqual(blocks.first?.work, false)
        XCTAssertEqual(blocks.first?.start, 810 * 60)
        XCTAssertEqual(blocks[1].start, 900 * 60)
        XCTAssertEqual(blocks[1].duration, 1500)
        XCTAssertNotEqual(blocks[0].round, blocks[1].round)
    }
}
