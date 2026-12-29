import SwiftUI

struct OffWorkReminderSettings: View {
    @Environment(AppState.self) private var state
    @State private var showHelp = false
    @State private var editing = false
    @State private var hours = 0
    @State private var minutes = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(L.offWorkSummaryLabel)
                Button { showHelp.toggle() } label: {
                    Image(systemName: "questionmark.circle")
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.borderless)
                .popover(isPresented: $showHelp) {
                    Text(L.offWorkSummaryHelp)
                        .font(.callout)
                        .padding(12)
                        .frame(width: 300)
                }
                Spacer()
                Toggle(L.offWorkSummaryLabel, isOn: Binding(
                    get: { state.config.offWorkSummaryEnabled || editing },
                    set: { enabled in
                        if enabled { editDuration() }
                        else { state.config.offWorkSummaryEnabled = false }
                    }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(.green)
            }

            if state.config.offWorkSummaryEnabled {
                HStack {
                    Text(L.workDuration)
                    Button(action: editDuration) {
                        Label(L.formatWorkTime(state.config.offWorkDurationMinutes), systemImage: "pencil")
                    }
                    .controlSize(.small)
                    Spacer()
                    Text(checkInStatus)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
        }
        .font(.subheadline)
        .sheet(isPresented: $editing) { durationEditor }
    }

    private var checkInStatus: String {
        guard let start = state.todayWorkStart else { return L.waitingForWorkInput }
        let end = OffWorkSchedule.deadline(from: start, minutes: state.config.offWorkDurationMinutes)
        let nextDay = !Calendar.current.isDate(start, inSameDayAs: end)
        return L.workCheckInStatus(hhmmFromDate(start), hhmmFromDate(end),
                                   nextDay: nextDay, workDay: state.config.isWorkDay(at: start))
    }

    private func editDuration() {
        hours = state.config.offWorkDurationMinutes / 60
        minutes = state.config.offWorkDurationMinutes % 60
        editing = true
    }

    private var durationEditor: some View {
        let duration = hours * 60 + minutes
        return VStack(alignment: .leading, spacing: 16) {
            Text(L.offWorkSummaryLabel).font(.headline)
            Text(L.offWorkSummaryHelp)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Text(L.workDuration)
                Spacer()
                Picker(L.unitHours, selection: $hours) {
                    ForEach(0..<24) { Text("\($0) \(L.unitHours)").tag($0) }
                }
                .labelsHidden()
                .frame(width: 96)
                Picker(L.unitMinutes, selection: $minutes) {
                    ForEach(0..<60) { Text("\($0) \(L.unitMinutes)").tag($0) }
                }
                .labelsHidden()
                .frame(width: 96)
            }
            HStack {
                Spacer()
                Button(L.cancel) { editing = false }
                    .keyboardShortcut(.cancelAction)
                Button(state.config.offWorkSummaryEnabled ? L.saveWorkDuration : L.enableOffWork) {
                    state.config.offWorkDurationMinutes = duration
                    state.config.offWorkSummaryEnabled = true
                    editing = false
                }
                .disabled(!OffWorkSchedule.durationRange.contains(duration))
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 400)
    }
}
