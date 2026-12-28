import SwiftUI

private func clock(_ seconds: Int) -> String {
    let time = String(format: "%02d:%02d", seconds / 3600, seconds / 60 % 60)
    return seconds % 60 == 0 ? time : time + String(format: ":%02d", seconds % 60)
}

// Blocks use local seconds. The ruler runs continuously from the start of the shift.
struct PlanAxis {
    let start: Int
    let minutes: Int
    let scale: CGFloat
    var width: CGFloat { CGFloat(minutes) * scale }

    init(hours: [Range<Int>], availableWidth: CGFloat) {
        start = hours.first?.lowerBound ?? 0
        minutes = hours.reduce(0) { $0 + $1.count }
        scale = max(2.5, availableWidth / CGFloat(max(1, minutes)))
    }

    func x(_ second: Int) -> CGFloat {
        let offset = second - start * 60
        return CGFloat(offset < 0 ? offset + 86400 : offset) * scale / 60
    }

    func second(at x: CGFloat) -> Int {
        (start * 60 + Int(x / scale * 60)) % 86400
    }
}

struct DayPlanTab: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var state = state
        let config = state.config
        let spans = config.planWindows.map { $0.lowerBound * 60..<$0.upperBound * 60 }
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(config.eyeCareMode ? L.planEyeCare : L.planHint)
                    .font(.caption).foregroundStyle(.secondary)
                if let first = spans.first {
                    DayPlanEditor(hours: config.planHours, spans: spans, defaults: config.defaultRhythm,
                                  plan: $state.config.dayPlan, span: first)
                        .id(spans)
                        .disabled(config.eyeCareMode)
                } else {
                    Text(L.planEmpty).foregroundStyle(.secondary)
                }
            }
            .padding(16)
        }
    }
}

private struct DayPlanEditor: View {
    typealias Period = DayPlan.Period
    typealias Edit = (span: Range<Int>, index: Int, before: Period, after: Period)
    let hours: [Range<Int>]
    let spans: [Range<Int>]
    let defaults: Rhythm
    @Binding var plan: DayPlan
    @State var span: Range<Int>
    @State private var draft: Period?
    @State private var undo: [Edit] = []
    @State private var redo: [Edit] = []
    @State private var index = 0
    @State private var gap: Range<Int>?
    @State private var wholeGroup = false
    @State private var dragPart: Period.DragPart?

    private var period: Period { draft ?? saved }
    private var saved: Period { plan.periods[span.lowerBound / 60] ?? Period() }

    var body: some View {
        let layouts = spans.map { range in
            let schedule = range == span ? period : plan.periods[range.lowerBound / 60] ?? Period()
            return schedule.layout(in: range, defaults: defaults)
        }
        let active = spans.firstIndex(of: span) ?? 0
        let items = layouts[active]
        let priorRounds = layouts.prefix(active).reduce(0) { $0 + Set($1.map(\.round)).count }
        let selected = gap == nil && items.indices.contains(index) ? items[index] : nil
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "square.fill").foregroundStyle(.green)
                Text(L.planWork)
                Image(systemName: "square.fill").foregroundStyle(.orange)
                Text(L.planRest)
                Image(systemName: "square.dashed").foregroundStyle(.secondary)
                Text(L.planFree)
                Spacer()
                history
            }
            .controlSize(.small)
            timeline(layouts.flatMap { $0 }, selected)
            controls(items, selected, priorRounds: priorRounds)
        }
        .monospacedDigit()
        .padding(14)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
    }

    private var history: some View {
        HStack {
            Button(L.planUndo, systemImage: "arrow.uturn.backward") {
                if let edit = undo.popLast() {
                    redo.append(edit)
                    restore(edit, to: edit.before)
                }
            }
            .disabled(undo.isEmpty)
            .keyboardShortcut("z")
            Button(L.planRedo, systemImage: "arrow.uturn.forward") {
                if let edit = redo.popLast() {
                    undo.append(edit)
                    restore(edit, to: edit.after)
                }
            }
            .disabled(redo.isEmpty)
            .keyboardShortcut("z", modifiers: [.command, .shift])
        }
    }

    private func restore(_ edit: Edit, to period: Period) {
        span = edit.span
        plan.periods[edit.span.lowerBound / 60] = period
        let items = period.layout(in: edit.span, defaults: defaults)
        index = min(edit.index, max(0, items.count - 1))
        gap = items.isEmpty ? edit.span : nil
        wholeGroup = false
    }

    private func controls(_ items: [DayPlan.Block], _ selected: DayPlan.Block?, priorRounds: Int) -> some View {
        let rhythm = period.rhythm ?? defaults
        return VStack(spacing: 12) {
            Text(L.planDrag)
                .font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Divider()
            HStack {
                if let gap {
                    Text(L.planFree)
                    Text("\(clock(gap.lowerBound))–\(clock(gap.upperBound))")
                    Menu {
                        Button(L.planWork, systemImage: "briefcase") {
                            insert(work: true, in: gap, items: items)
                        }
                        Button(L.planRest, systemImage: "cup.and.saucer") {
                            insert(work: false, in: gap, items: items)
                        }
                        .disabled(gap.count < 20)
                    } label: {
                        Label(L.planAdd, systemImage: "plus")
                    }
                    .fixedSize()
                    .controlSize(.small)
                } else if let selected, !wholeGroup {
                    Text(L.planRoundNumber(priorRounds + Set(items.prefix(index + 1).map(\.round)).count))
                    Button(selected.work ? L.deleteWork : L.deleteRest, systemImage: "trash", role: .destructive) {
                        var copy = saved
                        copy.delete(selected, in: span, defaults: defaults)
                        draft = copy
                        gap = Period.gap(at: selected.start, in: copy.blocks ?? [], span: span)
                        commit()
                    }
                    .controlSize(.small)
                } else {
                    Text("\(clock(span.lowerBound))–\(clock(span.upperBound))")
                }
                Spacer()
                Picker("", selection: $wholeGroup) {
                    Text(L.planRound).tag(false)
                    Text(L.planGroup).tag(true)
                }
                .labelsHidden().pickerStyle(.segmented).frame(width: 218)
                .disabled(gap != nil)
            }
            ForEach([true, false], id: \.self) { work in
                let match = items.first { $0.round == selected?.round && $0.work == work }
                let standard = work ? rhythm.workMinutes * 60 : rhythm.breakSeconds
                let value = wholeGroup ? standard : match?.duration
                durationRow(work: work, value: value, items: items, match: match)
            }
        }
    }

    private func insert(work: Bool, in gap: Range<Int>, items: [DayPlan.Block]) {
        var copy = saved
        copy.add(work: work, in: gap, span: span, defaults: defaults)
        guard copy != saved else { return }
        draft = copy
        index = items.prefix { $0.end <= gap.lowerBound }.count
        self.gap = nil
        commit()
    }

    private func durationRow(work: Bool, value: Int?, items: [DayPlan.Block], match: DayPlan.Block?) -> some View {
        let lower = work ? min(60, value ?? 60) : 20
        let upper: Int
        if !wholeGroup, let match, let i = items.firstIndex(of: match) {
            var expanded = items
            Period.resize(&expanded, index: i, seconds: span.count, span: span)
            upper = expanded[i].duration
        } else {
            let timing = saved.rhythm ?? defaults
            upper = span.count - (work ? timing.breakSeconds : timing.workMinutes * 60)
        }
        let increment = work ? 60 : 10
        let label = work ? L.workDuration : L.breakDuration
        let seconds = value ?? lower
        let binding = Binding<Double>(get: { Double(seconds) }, set: { newValue in
            let ticks = Int(((newValue - Double(lower)) / Double(increment)).rounded())
            resize(work: work, value: min(upper, lower + ticks * increment))
        })
        return HStack {
            Text(label).frame(width: 102, alignment: .leading)
            Slider(value: binding, in: Double(lower)...Double(max(lower + increment, seconds, upper)),
                   onEditingChanged: { if !$0 { commit() } })
                .tint(work ? .green : .orange)
                .accessibilityLabel(label)
            Text(value.map(L.formatBreakDuration) ?? "—")
                .frame(width: 92, alignment: .trailing)
            Stepper(label, onIncrement: seconds < upper ? {
                resize(work: work, value: min(upper, seconds + increment))
                commit()
            } : nil, onDecrement: seconds > lower ? {
                resize(work: work, value: max(lower, seconds - increment))
                commit()
            } : nil).labelsHidden()
        }
        .disabled(value == nil || (upper <= lower && seconds <= lower))
    }

    private func timeline(_ items: [DayPlan.Block], _ selected: DayPlan.Block?) -> some View {
        VStack(spacing: 6) {
            GeometryReader { proxy in
                let axis = PlanAxis(hours: hours, availableWidth: proxy.size.width)
                ScrollView(.horizontal) {
                    Canvas { context, _ in
                        draw(&context, items: items, axis: axis, selected: selected)
                    }
                    .frame(width: axis.width, height: 110)
                    .contentShape(Rectangle())
                    .gesture(drag(axis))
                }
                .scrollIndicators(.visible, axes: .horizontal)
            }
            .frame(height: 122)
            // Keep the precise selection visible even at the viewport edges.
            Group {
                if let selected {
                    let color: Color = selected.work ? .green : .orange
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.left.and.right").foregroundStyle(color)
                        Text(selected.work ? L.planWork : L.planRest)
                        Text(L.formatBreakDuration(selected.duration)).bold()
                        Text("\(clock(selected.start))–\(clock(selected.end))")
                    }
                    .font(.caption)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.background, in: Capsule())
                    .overlay(Capsule().stroke(color))
                } else {
                    Color.clear
                }
            }
            .frame(height: 24)
        }
    }

    private func draw(_ context: inout GraphicsContext, items: [DayPlan.Block],
                      axis: PlanAxis, selected: DayPlan.Block?) {
        let width = axis.width
        for offset in 0...axis.minutes {
            let minute = axis.start + offset
            let edge = offset == 0 || offset == axis.minutes
            guard edge || minute % 5 == 0 else { continue }
            let x = CGFloat(offset) * axis.scale
            let major = edge || minute % 30 == 0
            if edge || (major && x >= 56 && width - x >= 56) {
                let time = minute == 1440 && edge ? 1440 : minute % 1440
                let label = Text(clock(time * 60)).font(.caption).foregroundColor(.secondary)
                context.draw(label, at: CGPoint(x: min(width - 18, max(18, x)), y: 10))
            }
            context.fill(Path(CGRect(x: x, y: major ? 19 : 24, width: 1, height: major ? 12 : 7)),
                         with: .color(.secondary.opacity(0.35)))
        }
        let top: CGFloat = 33
        let height: CGFloat = 70
        func rect(_ start: Int, _ end: Int) -> CGRect {
            CGRect(x: axis.x(start), y: top, width: axis.x(end) - axis.x(start), height: height)
        }
        // Only gaps inside scheduled hours accept new blocks.
        let track = CGRect(x: 0, y: top, width: width, height: height)
        context.fill(Path(track), with: .color(.gray.opacity(0.16)))
        var stripes = Path()
        for x in stride(from: -height, to: width, by: 6) {
            stripes.move(to: CGPoint(x: x, y: track.maxY))
            stripes.addLine(to: CGPoint(x: x + height, y: top))
        }
        var available = Path()
        for range in spans { available.addRect(rect(range.lowerBound, range.upperBound)) }
        var striped = context
        striped.clip(to: available)
        striped.stroke(stripes, with: .color(.gray.opacity(0.35)))
        if let gap {
            let highlight = Path(rect(gap.lowerBound, gap.upperBound))
            context.fill(highlight, with: .color(.blue.opacity(0.12)))
            context.stroke(highlight, with: .color(.blue), lineWidth: 3)
        }
        if let selected {
            for second in [selected.start, selected.end] {
                let handle = CGRect(x: axis.x(second) - 4, y: track.maxY - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: handle), with: .color(selected.work ? .green : .orange))
            }
        }
        for item in items {
            let area = rect(item.start, item.end)
            let block = Path(roundedRect: area, cornerRadius: min(4, area.width / 3))
            let color: Color = item.work ? .green : .orange
            context.fill(block, with: .color(Color(nsColor: .controlBackgroundColor)))
            context.fill(block, with: .color(color.opacity(item.work ? 0.35 : 0.65)))
            if item == selected {
                context.stroke(block, with: .color(color), lineWidth: 3)
                if area.width > 12 {
                    for x in [area.minX + 3, area.maxX - 5] {
                        context.fill(Path(CGRect(x: x, y: area.midY - 8, width: 2, height: 16)), with: .color(color))
                    }
                }
            }
            if area.width > 34 {
                let text = area.width > 92 ? L.formatBreakDuration(item.duration) : "\(item.duration / 60)"
                context.draw(Text(text).font(.callout.bold()), at: CGPoint(x: area.midX, y: area.midY))
            }
        }
    }

    private func drag(_ axis: PlanAxis) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { event in
                // Local coordinates already include the horizontal scroll offset.
                let point = event.startLocation
                let second = axis.second(at: point.x)
                guard (33...110).contains(point.y) else { return }
                let target = spans.first { $0.contains(second) } ?? span
                let original = plan.periods[target.lowerBound / 60] ?? Period()
                let items = original.layout(in: target, defaults: defaults)
                if dragPart == nil {
                    // The selected edge handles extend below the track even for a short break.
                    if target == span, point.y >= 99, gap == nil, items.indices.contains(index),
                       abs(axis.x(items[index].start) - point.x) <= 6 || abs(axis.x(items[index].end) - point.x) <= 6 {
                        let block = items[index]
                        wholeGroup = false
                        dragPart = point.x - axis.x(block.start) < axis.x(block.end) - point.x ? .start : .end
                    } else {
                        guard point.y < 103, target.contains(second) else { return }
                        wholeGroup = false
                        span = target
                        if let empty = Period.gap(at: second, in: items, span: target) {
                            gap = empty
                            return
                        }
                        guard let hit = items.firstIndex(where: { ($0.start..<$0.end).contains(second) }) else { return }
                        gap = nil
                        index = hit
                        let block = items[hit]
                        let grip = min(6, CGFloat(block.duration) * axis.scale / 180)
                        if point.x - axis.x(block.start) < grip {
                            dragPart = .start
                        } else if axis.x(block.end) - point.x < grip {
                            dragPart = .end
                        } else {
                            dragPart = .body
                        }
                    }
                }
                guard let dragPart, items.indices.contains(index) else { return }
                let delta = Int((event.translation.width / axis.scale).rounded()) * 60
                var updated = items
                switch dragPart {
                case .body:
                    Period.move(&updated, index: index, delta: delta, span: target)
                case .start, .end:
                    let value = items[index].duration + (dragPart == .start ? -delta : delta)
                    Period.resize(&updated, index: index, seconds: value, span: target, left: dragPart == .start)
                }
                var copy = original
                if updated != items { copy.blocks = updated }
                draft = copy
            }
            .onEnded { _ in
                dragPart = nil
                commit()
            }
    }

    private func resize(work: Bool, value: Int) {
        var copy = saved
        var items = saved.layout(in: span, defaults: defaults)
        if wholeGroup {
            var rhythm = copy.rhythm ?? defaults
            if work {
                rhythm.workMinutes = value / 60
            } else {
                rhythm.breakSeconds = value
            }
            copy.apply(rhythm, in: span, defaults: defaults)
            index = 0
        } else {
            guard items.indices.contains(index) else { return }
            let round = items[index].round
            guard let i = items.firstIndex(where: { $0.work == work && $0.round == round }) else { return }
            Period.resize(&items, index: i, seconds: value, span: span)
            copy.blocks = items
            index = i
        }
        draft = copy
    }

    private func commit() {
        defer { draft = nil }
        guard let draft, draft != saved else { return }
        undo.append((span, index, saved, draft))
        redo.removeAll()
        plan.periods[span.lowerBound / 60] = draft
    }
}
