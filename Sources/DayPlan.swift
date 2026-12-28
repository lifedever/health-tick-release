import Foundation

struct Rhythm: Codable, Equatable {
    var workMinutes: Int
    var breakSeconds: Int

    // Persisted timer values must fit in signed 32-bit seconds.
    static let workRange = 1...(Int(Int32.max) / 60)
    static let breakRange = 20...Int(Int32.max)

    var isValid: Bool {
        Self.workRange.contains(workMinutes) && Self.breakRange.contains(breakSeconds)
    }
}

/// Boundaries use local minutes since midnight. Rounds keep seconds for short breaks.
struct DayPlan: Codable, Equatable {
    var periods: [Int: Period] = [:]  // keyed by the start of the available time window
    var layoutVersion: Int? = 2  // Missing on plans split for the old fixed-width editor.

    struct Block: Codable, Equatable {
        var round: Int
        let work: Bool
        var start: Int
        var end: Int
        var duration: Int { end - start }
        var minimum: Int { work ? min(60, duration) : 20 }
    }

    struct Period: Codable, Equatable {
        var rhythm: Rhythm?
        // Once edited, actual positions are authoritative. Missing blocks stay missing.
        var blocks: [Block]?
        var hasDeletions = false

        fileprivate func valid(from start: Int) -> Bool {
            guard (0..<1440).contains(start), rhythm?.isValid != false else { return false }
            var end = start * 60
            for block in blocks ?? [] {
                guard (0..<86400).contains(block.round), block.start >= end, block.end <= 86400,
                      block.start < block.end, block.work || block.duration >= 20 else { return false }
                end = block.end
            }
            return true
        }

        mutating func delete(_ selected: Block, in span: Range<Int>, defaults: Rhythm) {
            blocks = layout(in: span, defaults: defaults).filter { $0 != selected }
            hasDeletions = true
        }

        func layout(in span: Range<Int>, defaults: Rhythm) -> [Block] {
            if let blocks {
                return blocks.filter { $0.start >= span.lowerBound && $0.end <= span.upperBound }
            }
            let timing = rhythm ?? defaults
            let work = timing.workMinutes * 60
            let length = work + timing.breakSeconds
            return (0..<(span.count / length)).flatMap { i in
                let start = span.lowerBound + i * length
                return [
                    Block(round: i, work: true, start: start, end: start + work),
                    Block(round: i, work: false, start: start + work, end: start + length)
                ]
            }
        }

        enum DragPart { case start, body, end }

        static func gap(at second: Int, in items: [Block], span: Range<Int>) -> Range<Int>? {
            guard span.contains(second) else { return nil }
            let start = items.last(where: { $0.start <= second })?.end ?? span.lowerBound
            let end = items.first(where: { $0.start > second })?.start ?? span.upperBound
            return start <= second ? start..<end : nil
        }

        mutating func add(work: Bool, in gap: Range<Int>, span: Range<Int>, defaults: Rhythm) {
            let items = layout(in: span, defaults: defaults)
            guard gap.count >= (work ? 1 : 20),
                  Self.gap(at: gap.lowerBound, in: items, span: span) == gap else { return }
            let i = items.firstIndex { $0.start >= gap.upperBound } ?? items.count
            // Reconnect the matching half of a round when it is still present.
            let neighbour = work ? i : i - 1
            let round: Int
            if items.indices.contains(neighbour), items[neighbour].work != work,
               (work ? items[neighbour].start == gap.upperBound : items[neighbour].end == gap.lowerBound),
               !items.contains(where: { $0.round == items[neighbour].round && $0.work == work }) {
                round = items[neighbour].round
            } else {
                round = (items.map(\.round).max() ?? -1) + 1
            }
            var updated = items
            updated.insert(Block(round: round, work: work, start: gap.lowerBound, end: gap.upperBound), at: i)
            blocks = updated
            hasDeletions = true
        }

        // Translate the block and push neighbours only as far as necessary.
        static func move(_ items: inout [Block], index: Int, delta: Int, span: Range<Int>) {
            let block = items[index]
            let occupiedBefore = items.prefix(index).reduce(0) { $0 + $1.duration }
            let occupiedAfter = items.dropFirst(index + 1).reduce(0) { $0 + $1.duration }
            let offset = min(span.upperBound - occupiedAfter - block.end,
                             max(span.lowerBound + occupiedBefore - block.start, delta))
            items[index].start += offset
            items[index].end += offset
            if offset > 0 {
                for i in items.indices.dropFirst(index + 1) {
                    let push = items[i - 1].end - items[i].start
                    if push <= 0 { break }
                    items[i].start += push
                    items[i].end += push
                }
            } else if offset < 0 {
                for i in items.indices.prefix(index).reversed() {
                    let push = items[i].end - items[i + 1].start
                    if push <= 0 { break }
                    items[i].start -= push
                    items[i].end -= push
                }
            }
        }

        // Opposite types share the edge where they touch. The neighbour's
        // outer edge stays fixed. A gap can be occupied by its adjacent edge.
        static func resize(_ items: inout [Block], index: Int, seconds: Int, span: Range<Int>, left: Bool = false) {
            let block = items[index]
            let length = min(span.count, max(block.minimum, seconds))
            let neighbour = index + (left ? -1 : 1)
            let adjacent = items.indices.contains(neighbour) ? items[neighbour] : nil
            let touches = left ? adjacent?.end == block.start : adjacent?.start == block.end
            let shared = touches && adjacent?.work != block.work
            if left {
                var floor = adjacent?.end ?? span.lowerBound
                if shared, let adjacent { floor = adjacent.start + adjacent.minimum }
                items[index].start = max(floor, block.end - length)
                if shared { items[neighbour].end = items[index].start }
            } else {
                var ceiling = adjacent?.start ?? span.upperBound
                if shared, let adjacent { ceiling = adjacent.end - adjacent.minimum }
                items[index].end = min(ceiling, block.start + length)
                if shared { items[neighbour].start = items[index].end }
            }
        }

        mutating func apply(_ timing: Rhythm, in span: Range<Int>, defaults: Rhythm) {
            var items = layout(in: span, defaults: defaults)
            rhythm = timing
            guard hasDeletions else {
                blocks = nil
                return
            }
            // Bulk edits also respect deleted intervals. Resize within each occupied run.
            for i in items.indices.reversed() {
                let end = items[i].end
                let next = i + 1 < items.count ? items[i + 1].start : span.upperBound
                let value = items[i].work ? timing.workMinutes * 60 : timing.breakSeconds
                Self.resize(&items, index: i, seconds: next > end ? min(items[i].duration, value) : value, span: span)
            }
            blocks = items
        }
    }

    // Read previously saved A/B layouts once, preserving their absolute positions.
    private struct Legacy: Decodable {
        struct Split: Decodable {
            var boundary: Int?
            var groups: [Period]
        }
        var periods: [Int: Split]
    }

    // Only old saved plans used artificial boundaries at 09:00, 13:00 and 18:00.
    private static func oldWindows(in range: Range<Int>) -> [Range<Int>] {
        let cuts = [540, 780, 1080].filter {
            range.count > 360 && $0 - range.lowerBound >= 60 && range.upperBound - $0 >= 60
        }
        return zip([range.lowerBound] + cuts, cuts + [range.upperBound]).map { $0..<$1 }
    }

    private static func joined(_ parts: [(Range<Int>, Period)], defaults: Rhythm) -> Period {
        var blocks: [Block] = []
        var base = 0
        for (range, period) in parts {
            var rounds: [Int: Int] = [:]
            for var block in period.layout(in: range.lowerBound * 60..<range.upperBound * 60, defaults: defaults) {
                let previous = block.round
                block.round = rounds[previous] ?? (base + rounds.count)
                rounds[previous] = block.round
                blocks.append(block)
            }
            base += rounds.count
        }
        return Period(rhythm: parts.first?.1.rhythm, blocks: blocks,
                      hasDeletions: parts.contains { $0.1.hasDeletions })
    }

    static func decode(_ json: String, config: AppConfig = AppConfig()) -> DayPlan? {
        let data = Data(json.utf8)
        let decoder = JSONDecoder()
        var plan = DayPlan()
        if let legacy = try? decoder.decode(Legacy.self, from: data), !legacy.periods.isEmpty {
            let windows = config.planWindows.flatMap(oldWindows)
            for (start, old) in legacy.periods {
                guard (0..<1440).contains(start), old.groups.count == 2,
                      (start..<1440).contains(old.boundary ?? start),
                      old.groups.allSatisfy({ $0.valid(from: start) }) else { return nil }
                let stop = windows.first(where: { $0.lowerBound == start })?.upperBound ?? 1440
                let middle = start + (stop - start) / 2
                let initial = stop - start >= 240 ? middle / 60 * 60 : middle
                let split = stop - start < 60 ? stop : min(stop - 30, max(start + 30, old.boundary ?? initial))
                if old.groups.allSatisfy({ $0 == Period() }) { continue }
                plan.periods[start] = joined([(start..<split, old.groups[0]), (split..<stop, old.groups[1])],
                                             defaults: config.defaultRhythm)
            }
        } else {
            guard let decoded = try? decoder.decode(DayPlan.self, from: data),
                  decoded.periods.allSatisfy({ $0.value.valid(from: $0.key) }) else { return nil }
            if let version = decoded.layoutVersion { return version == 2 ? decoded : nil }
            plan.periods = decoded.periods
        }
        for window in config.planWindows {
            let pieces = oldWindows(in: window)
            guard pieces.count > 1, pieces.contains(where: { plan.periods[$0.lowerBound] != nil }) else { continue }
            let parts = pieces.map { ($0, plan.periods.removeValue(forKey: $0.lowerBound) ?? Period()) }
            plan.periods[window.lowerBound] = joined(parts, defaults: config.defaultRhythm)
        }
        return plan
    }
}

extension AppConfig {
    var defaultRhythm: Rhythm {
        Rhythm(workMinutes: max(1, workMinutes), breakSeconds: max(20, breakSeconds))
    }

    // An overnight shift starts in the evening, before its post-midnight hours.
    var planHours: [Range<Int>] {
        guard workHoursEnabled else { return [0..<1440] }
        let hours = QuietHourPeriod(start: workStartTime, end: workEndTime).minutes
        return hours.rangeView.reversed()
    }

    // Daily quiet hours stay visible on the axis, but are not editable.
    // Weekday-specific quiet hours only suspend the timer on applicable dates.
    var planWindows: [Range<Int>] {
        var quiet = IndexSet()
        for period in quietHours where period.weekdays?.isEmpty != false || period.weekdays?.count == 7 {
            quiet.formUnion(period.minutes)
        }
        return planHours.flatMap { hours in
            IndexSet(integersIn: hours).subtracting(quiet).rangeView
        }
    }

    func planSlot(at date: Date) -> PlanSlot? {
        guard !eyeCareMode, isWorkDay(at: date),
              !quietHours.contains(where: { $0.isActive(at: date) }) else { return nil }
        let time = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        let minute = (time.hour ?? 0) * 60 + (time.minute ?? 0)
        guard let window = planWindows.first(where: { $0.contains(minute) }) else { return nil }
        let period = dayPlan.periods[window.lowerBound] ?? DayPlan.Period()
        let second = minute * 60 + (time.second ?? 0)
        let span = (window.lowerBound * 60)..<(window.upperBound * 60)
        let blocks = period.layout(in: span, defaults: defaultRhythm)
        let remaining = blocks.drop { $0.end <= second }
        let origin = floor(date.timeIntervalSince1970) - Double(second)
        guard let block = remaining.first, block.start <= second else {
            let end = remaining.first?.start ?? span.upperBound
            return PlanSlot(until: Date(timeIntervalSince1970: origin + Double(end)), block: nil)
        }
        let rest = remaining.dropFirst().first
        let follows = rest?.start == block.end && rest?.work == false
        return PlanSlot(until: Date(timeIntervalSince1970: origin + Double(block.end)),
                        block: block, nextBreak: follows ? rest?.duration : nil)
    }
}

struct PlanSlot {
    let until: Date
    let block: DayPlan.Block?
    var nextBreak: Int?
}
