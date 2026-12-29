import Foundation
import AppKit
import SwiftUI

enum BreakPosition: String, CaseIterable, Equatable {
    case menuWindow = "menu_window"
    case topRight = "top_right"
    case topLeft = "top_left"
    case center = "center"
    case fullscreen = "fullscreen"

    var label: String {
        switch self {
        case .menuWindow: return L.posMenuWindow
        case .topRight: return L.posTopRight
        case .topLeft: return L.posTopLeft
        case .center: return L.posCenter
        case .fullscreen: return L.posFullscreen
        }
    }
}

enum BreakDisplayTarget: String, CaseIterable, Equatable {
    case activeScreen = "active"
    case allScreens = "all"
    case specific = "specific"

    var label: String {
        switch self {
        case .activeScreen: return L.displayTargetActive
        case .allScreens: return L.displayTargetAll
        case .specific: return L.displayTargetSpecific
        }
    }
}

enum AppAppearance: String, CaseIterable, Equatable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var label: String {
        switch self {
        case .system: return L.appearanceSystem
        case .light: return L.appearanceLight
        case .dark: return L.appearanceDark
        }
    }
}

struct QuietHourPeriod: Codable, Equatable, Identifiable {
    var id: UUID
    var start: String  // "HH:mm"
    var end: String    // "HH:mm"
    var weekdays: Set<Int>?  // nil or empty = every day; Calendar weekday: 1=Sun,2=Mon,...,7=Sat

    init(id: UUID = UUID(), start: String, end: String, weekdays: Set<Int>? = nil) {
        self.id = id
        self.start = start
        self.end = end
        self.weekdays = weekdays
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? container.decode(UUID.self, forKey: .id)) ?? UUID()
        self.start = try container.decode(String.self, forKey: .start)
        self.end = try container.decode(String.self, forKey: .end)
        self.weekdays = try container.decodeIfPresent(Set<Int>.self, forKey: .weekdays)
    }

    func applies(on weekday: Int) -> Bool {
        guard let weekdays, !weekdays.isEmpty else { return true }
        return weekdays.contains(weekday)
    }

    var minutes: IndexSet {
        func minute(_ value: String) -> Int? {
            if value == "24:00" { return 1440 }
            let parts = value.split(separator: ":")
            guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]),
                  (0..<24).contains(h), (0..<60).contains(m) else { return nil }
            return h * 60 + m
        }
        guard let from = minute(start), let to = minute(end) else { return [] }
        if from <= to { return IndexSet(integersIn: from..<to) }
        return IndexSet(integersIn: from..<1440).union(IndexSet(integersIn: 0..<to))
    }

    func isActive(at date: Date) -> Bool {
        let cal = Calendar.current
        return applies(on: cal.component(.weekday, from: date))
            && minutes.contains(cal.component(.hour, from: date) * 60 + cal.component(.minute, from: date))
    }

    /// Returns the Date when this period ends, given a reference date
    func endDate(from date: Date) -> Date? {
        let cal = Calendar.current
        let endParts = end.split(separator: ":").compactMap { Int($0) }
        guard endParts.count == 2 else { return nil }
        var endDate = cal.date(bySettingHour: endParts[0], minute: endParts[1], second: 0, of: date)!
        // If end is before now (crosses midnight), it's tomorrow
        if endDate <= date {
            endDate = cal.date(byAdding: .day, value: 1, to: endDate)!
        }
        return endDate
    }

    /// Returns the Date when this period starts next, given a reference date (for work hours: when work resumes)
    func startDate(from date: Date) -> Date? {
        let cal = Calendar.current
        let startParts = start.split(separator: ":").compactMap { Int($0) }
        guard startParts.count == 2 else { return nil }
        var startDate = cal.date(bySettingHour: startParts[0], minute: startParts[1], second: 0, of: date)!
        // If start is before now, it's tomorrow
        if startDate <= date {
            startDate = cal.date(byAdding: .day, value: 1, to: startDate)!
        }
        return startDate
    }
}

struct BreakActivity {
    let icon: String
    let textZh: String
    let textEn: String

    var text: String { L.isZhAccess ? textZh : textEn }
}

let breakActivities: [BreakActivity] = [
    BreakActivity(icon: "figure.walk", textZh: "起来走走，活动一下身体", textEn: "Take a walk and stretch your body"),
    BreakActivity(icon: "eye", textZh: "远眺窗外，放松眼睛", textEn: "Look out the window, relax your eyes"),
    BreakActivity(icon: "drop.fill", textZh: "喝杯水，补充水分", textEn: "Drink some water, stay hydrated"),
    BreakActivity(icon: "figure.flexibility", textZh: "做几个简单的拉伸动作", textEn: "Do some simple stretches"),
    BreakActivity(icon: "wind", textZh: "深呼吸，放松身心", textEn: "Take deep breaths, relax your mind"),
    BreakActivity(icon: "hand.raised.fingers.spread", textZh: "活动手腕，预防鼠标手", textEn: "Flex your wrists to prevent strain"),
    BreakActivity(icon: "moon.fill", textZh: "闭眼休息，让大脑放松", textEn: "Close your eyes and rest your mind"),
    BreakActivity(icon: "arrow.up.and.down", textZh: "伸展脊柱，改善坐姿", textEn: "Stretch your spine, improve posture"),
]

func keyCodeToString(_ keyCode: UInt16) -> String {
    switch keyCode {
    case 36: return "↩"
    case 48: return "⇥"
    case 49: return "␣"
    case 51: return "⌫"
    case 53: return "⎋"
    case 76: return "⌅"
    case 123: return "←"
    case 124: return "→"
    case 125: return "↓"
    case 126: return "↑"
    case 0: return "A"; case 1: return "S"; case 2: return "D"; case 3: return "F"
    case 4: return "H"; case 5: return "G"; case 6: return "Z"; case 7: return "X"
    case 8: return "C"; case 9: return "V"; case 11: return "B"; case 12: return "Q"
    case 13: return "W"; case 14: return "E"; case 15: return "R"; case 16: return "Y"
    case 17: return "T"; case 18: return "1"; case 19: return "2"; case 20: return "3"
    case 21: return "4"; case 22: return "6"; case 23: return "5"; case 24: return "="
    case 25: return "9"; case 26: return "7"; case 27: return "-"; case 28: return "8"
    case 29: return "0"; case 31: return "O"; case 32: return "U"; case 34: return "I"
    case 35: return "P"; case 37: return "L"; case 38: return "J"; case 40: return "K"
    case 45: return "N"; case 46: return "M"
    case 122: return "F1"; case 120: return "F2"; case 99: return "F3"; case 118: return "F4"
    case 96: return "F5"; case 97: return "F6"; case 98: return "F7"; case 100: return "F8"
    default: return "?"
    }
}

struct AppConfig: Equatable {
    var workMinutes: Int = 60 {
        didSet { retimePlan(from: Rhythm(workMinutes: max(1, oldValue), breakSeconds: max(20, breakSeconds))) }
    }
    var breakSeconds: Int = 120 {
        didSet { retimePlan(from: Rhythm(workMinutes: max(1, workMinutes), breakSeconds: max(20, oldValue))) }
    }
    var dayPlan = DayPlan()
    var eyeCareMode: Bool = false
    var savedWorkMinutes: Int = 60
    var savedBreakSeconds: Int = 120
    var savedBreakConfirm: Bool = true
    var dailyGoal: Int = 8
    var reminders: [String] = [L.defaultReminder1, L.defaultReminder2]
    var soundEnabled: Bool = true
    var breakDetectSound: Bool = false
    var breakPosition: BreakPosition = .menuWindow
    var breakDisplayTarget: BreakDisplayTarget = .activeScreen
    var breakDisplaySpecificUUID: String? = nil
    var breakConfirm: Bool = true
    var alertSound: String = "Glass"
    var alertSoundRepeatCount: Int = 1
    var breakDetectSoundName: String = "Tink"
    var language: AppLanguage = .system
    var appearance: AppAppearance = .system
    var quietHours: [QuietHourPeriod] = []
    var workDays: Set<Int> = [2, 3, 4, 5, 6]  // Calendar weekday: 2=Mon...6=Fri
    var holidaySyncEnabled: Bool = false
    var holidayCalendar: [String: Bool] = [:]  // "yyyy-MM-dd" (China) → is work day
    var holidayCalendarNames: [String: String] = [:]  // "yyyy-MM-dd" → holiday name
    var holidayCalendarSyncedAt: String? = nil  // ISO8601
    var workHoursEnabled: Bool = false
    var workStartTime: String = "09:00"
    var workEndTime: String = "18:00"
    var offWorkSummaryEnabled: Bool = false
    var offWorkDurationMinutes = 8 * 60
    var tracksWorkStart: Bool { workHoursEnabled && offWorkSummaryEnabled }
    var shortcutEnabled: Bool = false
    var autoPauseOnGoal: Bool = false
    var longBreakEnabled: Bool = false
    var longBreakInterval: Int = 4            // every N cycles
    var longBreakSeconds: Int = 900           // 15 minutes default
    var preBreakNoticeEnabled: Bool = false
    var preBreakNoticeSeconds: Int = 60       // heads-up lead before a normal break
    var preBreakNoticeLongSeconds: Int = 120  // heads-up lead before a long break
    var autoCheckUpdate: Bool = true
    var resetOnScreenLock: Bool = true
    var shortcutKeyCode: UInt16 = 36  // Return
    var shortcutModifiers: UInt = 1048576  // Command

    var shortcutDisplay: String {
        var parts: [String] = []
        let mods = NSEvent.ModifierFlags(rawValue: shortcutModifiers)
        if mods.contains(.control) { parts.append("⌃") }
        if mods.contains(.option) { parts.append("⌥") }
        if mods.contains(.shift) { parts.append("⇧") }
        if mods.contains(.command) { parts.append("⌘") }
        parts.append(keyCodeToString(shortcutKeyCode))
        return parts.joined()
    }
}

struct Badge {
    let days: Int
    let icon: String
    let isTotal: Bool

    init(days: Int, icon: String, isTotal: Bool = false) {
        self.days = days
        self.icon = icon
        self.isTotal = isTotal
    }

    var name: String { isTotal ? L.totalBadgeName(days) : L.badgeName(days) }
    var desc: String { isTotal ? L.totalBadgeDesc(days) : L.badgeDesc(days) }
}

let allBadges: [Badge] = [
    Badge(days: 3, icon: "👣"),
    Badge(days: 7, icon: "🌱"),
    Badge(days: 14, icon: "🌿"),
    Badge(days: 21, icon: "🌳"),
    Badge(days: 30, icon: "🛡️"),
    Badge(days: 50, icon: "⭐"),
    Badge(days: 60, icon: "💪"),
    Badge(days: 90, icon: "👑"),
    Badge(days: 100, icon: "🏆"),
    Badge(days: 180, icon: "💎"),
    Badge(days: 365, icon: "🐉"),
]

let allTotalBadges: [Badge] = [
    Badge(days: 10, icon: "📌", isTotal: true),
    Badge(days: 20, icon: "✌️", isTotal: true),
    Badge(days: 50, icon: "🎖️", isTotal: true),
    Badge(days: 100, icon: "💯", isTotal: true),
    Badge(days: 200, icon: "🎯", isTotal: true),
    Badge(days: 500, icon: "🚀", isTotal: true),
    Badge(days: 1000, icon: "🌟", isTotal: true),
    Badge(days: 2000, icon: "🔥", isTotal: true),
    Badge(days: 5000, icon: "🏅", isTotal: true),
]

enum AppPhase: String {
    case working
    case alerting
    case breaking
    case waiting
    case paused
}

/// Snapshot shown by the off-work summary card. Non-nil = the summary is active.
struct OffWorkSummaryData: Equatable {
    let workMinutes: Int
    let breakCount: Int
    let isToday: Bool
}

@MainActor
@Observable
final class AppState {
    var config: AppConfig {
        didSet {
            scheduleAutoSave()
            if config.tracksWorkStart != oldValue.tracksWorkStart ||
                config.offWorkDurationMinutes != oldValue.offWorkDurationMinutes {
                refreshOffWorkSchedule()
            }
        }
    }
    var phase: AppPhase = .working {
        didSet { setupShortcutMonitors() }
    }
    var remainingSeconds: Int = 0
    var todayDone: Int = 0
    var currentStreak: Int = 0
    var maxStreak: Int = 0
    var breakWarning: String = ""
    var breakSkipCount: Int = 0
    var isPreview: Bool = false

    /// Asks the MenuBarExtra panel to close itself via SwiftUI's dismiss —
    /// the system's own dismissal path. Never orderOut the panel from
    /// outside: on macOS 26 that permanently detaches it from all Spaces and
    /// later presentations stay invisible (issue #25).
    ///
    /// The request carries a timestamp because SwiftUI may swallow the
    /// onChange during an `.id` identity swap and REPLAY it at the next
    /// panel presentation — a stale replayed dismiss would instantly kill a
    /// panel the user just opened. Consumers must ignore expired requests.
    var menuPanelDismissRequest = 0
    var menuPanelDismissRequestedAt = Date.distantPast

    func requestMenuPanelDismiss() {
        Probe.log("requestMenuPanelDismiss #\(menuPanelDismissRequest + 1)")
        menuPanelDismissRequestedAt = Date()
        menuPanelDismissRequest += 1
    }
    let breakSkipNeeded = 3
    var lastSkipClickTime: Date?
    var weekData: [(String, Int)] = []
    var totalCount: Int = 0
    var todayWorkMinutes: Int = 0
    var weekWorkData: [(String, Int)] = []
    var isInQuietHours: Bool = false

    /// Which quiet-hour reasons the user has chosen to skip (via "continue working").
    /// When a new reason appears that isn't in this set, quiet hours will still trigger.
    private var skippedQuietReasons: Set<String> = []
    var overtimeActive: Bool { !skippedQuietReasons.isEmpty }
    var goalAutoStopped: Bool = false
    var showOnboarding: Bool = false
    var currentBreakActivity: BreakActivity?
    var currentReminder: String?
    /// When set, the off-work summary is showing (drives BreakCardView + MenuView rendering).
    var offWorkSummary: OffWorkSummaryData?
    var celebrateBadge: Badge?
    var todaySkipCount: Int = 0
    var quietRemainingSeconds: Int = 0
    var completedCycles: Int = 0
    /// Total seconds of the break currently in progress — normal or long break.
    /// The countdown ring divides by this so it stays accurate for long breaks
    /// (issue #28: the ring was hardcoded to config.breakSeconds and froze at
    /// 100% while a longer break counted down from above that value).
    var currentBreakTotalSeconds: Int = 0

    private var currentSessionId: Int64?
    private var currentSessionWorkConfig: Int = 0  // work_minutes at session creation
    private var planSlot: PlanSlot?
    private(set) var isPlanGap = false
    private var handledBreakUntil: Date?
    private(set) var currentWorkTotalSeconds = 0
    private var breakStartDate: Date?
    private var targetTime: Date = Date()
    private var pausedRemaining: Int = 0
    private var pausedPhase: AppPhase?
    private var timer: Timer?
    private var alertSoundBurstToken = UUID()
    private var quietCheckTimer: Timer?
    private var quietCountdownTimer: Timer?
    private var autoQuietPaused: Bool = false
    private var offWorkSchedule: OffWorkSchedule?
    var todayWorkStart: Date? { offWorkSchedule?.todayStart }
    private let workInput = WorkInput()
    private var offWorkDeadlineTimer: Timer?
    private var offWorkSummaryTimer: Timer?
    private var lastActiveDate: String = Database.todayString()
    private var lastWorkMinutesRefresh: Date = .distantPast
    private let db = Database.shared
    var overlayManager = BreakOverlayManager()

    private var autoSaveTimer: Timer?
    private var restartPromptTimer: Timer?
    private var lastSavedConfig: AppConfig?
    private let quickConfirmHotKey = QuickConfirmHotKey()
    private var screenLockTime: Date?

    var earnedTotalBadges: [Badge] {
        allTotalBadges.filter { totalCount >= $0.days }
    }

    var nextTotalBadge: Badge? {
        allTotalBadges.first(where: { totalCount < $0.days })
    }

    init() {
        config = db.loadConfig()
        L.lang = config.language
        // Defer appearance application — NSApp may not be ready during init
        DispatchQueue.main.async { [config] in
            Self.applyAppearance(config.appearance)
        }
        lastSavedConfig = config
        overlayManager.appState = self
        overlayManager.onForceEnd = { [weak self] in
            self?.forceEndBreak()
        }
        overlayManager.onBreakDone = { [weak self] in
            self?.onBreakDone()
        }
        restoreTimerState()
        refreshStats()

        // Warm up the lazily-created MenuBarExtra panel once the scene has
        // rendered — menuWindow-mode alerts can't show before the panel
        // object exists (see warmUpMenuPanelIfNeeded). Lives here, not in a
        // view lifecycle: init runs on EVERY launch path, including
        // background login launches that never create a window scene.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.overlayManager.warmUpMenuPanelIfNeeded()
        }

        startQuietCheckTimer()
        setupShortcutMonitors()
        setupDevDriver()

        // Pre-break notice enabled but authorization never decided (config
        // restored / migrated without passing through the settings toggle):
        // ask now so the first heads-up isn't silently dropped. No-op when
        // permission is already granted or denied.
        if config.preBreakNoticeEnabled {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                PreBreakNotifier.shared.requestAuthorization { _ in }
            }
        }

        refreshHolidayCalendarIfStale()

        // Delay so onChange in HealthTickApp can catch the transition
        if !db.isOnboardingCompleted() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.showOnboarding = true
            }
        }


        // Save timer state and close current session on app quit
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if self.config != self.lastSavedConfig { self.db.saveConfig(self.config) }
                self.workInput.stop()
                if let sid = self.currentSessionId {
                    self.db.endWork(sessionId: sid)
                    self.currentSessionId = nil
                }
                self.saveTimerState()
            }
        }

        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.config.tracksWorkStart else { return }
                self.workInput.prepareForSleep()
            }
        }

        // Detect day change after system wake from sleep
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: nil) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.checkDayChange()
                self.checkQuietHours()
                // Re-sync stats after wake (e.g. work minutes, streak)
                self.refreshStats()
            }
        }

        // Screen lock/unlock detection — reset timer when user returns after locking
        DistributedNotificationCenter.default().addObserver(forName: NSNotification.Name("com.apple.screenIsLocked"), object: nil, queue: nil) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.screenLockTime = Date()
            }
        }
        DistributedNotificationCenter.default().addObserver(forName: NSNotification.Name("com.apple.screenIsUnlocked"), object: nil, queue: nil) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handleScreenUnlock()
            }
        }

    }

    // MARK: - Holiday calendar refresh

    /// Background re-sync at startup if the stored calendar no longer covers the upcoming year.
    /// Silent on failure so an offline launch keeps using whatever data is already on disk.
    private func refreshHolidayCalendarIfStale() {
        guard config.holidaySyncEnabled else { return }
        let currentYear = HolidayCalendarService.chinaCalendar.component(.year, from: Date())
        let maxCoveredYear = config.holidayCalendarYears().last ?? 0
        guard maxCoveredYear < currentYear + 1 else { return }

        Task { [weak self] in
            do {
                let result = try await HolidayCalendarService.syncNationalHolidays()
                await MainActor.run { [weak self] in
                    guard let self else { return }
                    self.config.holidayCalendar = result.workDayOverrides
                    self.config.holidayCalendarNames = result.labels
                    self.config.holidayCalendarSyncedAt = HolidayCalendarService.iso8601.string(from: Date())
                }
            } catch {
                // Offline / API down — keep existing data, retry next launch.
            }
        }
    }

    // MARK: - Timer State Persistence

    private func restoreTimerState() {
        let savedDate = db.timerSaveDate()
        let today = Database.todayString()

        // Day changed since last save — start fresh
        if !savedDate.isEmpty && savedDate != today {
            db.clearTimerState()
            handleDayChange()
            return
        }

        // Close any orphan sessions from today (e.g. app crashed mid-work)
        db.closeTodayOrphanSessions()

        let saved = db.loadTimerState()
        let secs = saved.pausedRemaining ?? 0
        currentSessionWorkConfig = config.workMinutes
        currentWorkTotalSeconds = config.workMinutes * 60
        if saved.phase == "plan" { handledBreakUntil = saved.targetTime }
        if !config.eyeCareMode && saved.phase != "paused" {
            startWork()
            return
        }
        switch saved.phase {
        case "working" where secs > 0:
            phase = .working
            remainingSeconds = secs
            targetTime = Date().addingTimeInterval(Double(secs))
            openSession()
            startTicking()
        case "paused" where secs > 0:
            phase = .paused
            pausedRemaining = secs
            pausedPhase = .working
            remainingSeconds = secs
        case "alerting":
            // Was in alerting/breaking/waiting — restore to alerting without sound
            currentReminder = config.reminders.randomElement() ?? L.defaultBreakReminder
            if config.breakConfirm {
                phase = .alerting
                remainingSeconds = 0
                saveTimerState()
                // Re-present the alert UI — without this the app restores to
                // a phase with no window, no timer, and no way forward except
                // the user spontaneously opening the menu.
                overlayManager.showAlert()
            } else {
                // No confirm needed — go straight to break
                openSession()
                startBreak()
            }
        default:
            startWork()
        }
    }

    private func saveTimerState() {
        if planSlot != nil && (phase != .paused || isPlanGap) {
            db.saveTimerState(phase: "plan", targetTime: handledBreakUntil, pausedRemaining: nil)
            return
        }
        let savedPhase: String
        let remaining: Int
        switch phase {
        case .working:
            // A snoozed countdown is NOT restorable work: restoring it as
            // "working" would open a fresh few-minute session (restore's
            // working branch calls startSession) and book its minutes as
            // extra work. Persist as "alerting" instead — after a relaunch
            // the break is simply due again, which is also the honest state.
            savedPhase = snoozeActive ? "alerting" : "working"
            remaining = snoozeActive ? 0 : remainingSeconds
        case .paused:
            savedPhase = "paused"
            remaining = pausedRemaining
        case .alerting, .breaking, .waiting:
            savedPhase = "alerting"
            remaining = 0
        }
        db.saveTimerState(phase: savedPhase, targetTime: nil, pausedRemaining: remaining)
    }

    // MARK: - Timer

    /// Dev-build testing override: `defaults write
    /// com.lifedever.healthtick.dev devWorkSecondsOverride 10` shortens the
    /// work countdown for fast iteration. Release builds are unaffected
    /// (different defaults domain, no .dev bundle suffix).
    private var workDurationSeconds: Int {
        if Bundle.main.bundleIdentifier?.hasSuffix(".dev") == true {
            let dev = UserDefaults.standard.integer(forKey: "devWorkSecondsOverride")
            if dev > 0 { return dev }
        }
        return currentSessionWorkConfig * 60
    }

    /// Dev-build automation driver (probe investigations, issue #30): drives
    /// phase transitions from a CLI harness — no UI clicks, no Accessibility
    /// permission. Post a distributed notification from any local process:
    ///   healthtick.dev.confirmBreak / healthtick.dev.skipBreak /
    ///   healthtick.dev.snoozeBreak / healthtick.dev.confirmReturn /
    ///   healthtick.dev.dump
    /// Commands are phase-guarded so a dumb timed loop can post them
    /// repeatedly. Release builds (no .dev suffix) never register.
    private func setupDevDriver() {
        guard Bundle.main.bundleIdentifier?.hasSuffix(".dev") == true else { return }
        let center = DistributedNotificationCenter.default()
        center.addObserver(forName: .init("healthtick.dev.confirmBreak"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.phase == .alerting else { return }
                Probe.log("devDriver: confirmBreak")
                self.confirmBreak()
            }
        }
        center.addObserver(forName: .init("healthtick.dev.skipBreak"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.phase == .alerting else { return }
                Probe.log("devDriver: skipBreak")
                self.skipBreakFromAlert()
            }
        }
        center.addObserver(forName: .init("healthtick.dev.snoozeBreak"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.phase == .alerting else { return }
                Probe.log("devDriver: snoozeBreak")
                self.snoozeBreakFromAlert(minutes: 2)
            }
        }
        center.addObserver(forName: .init("healthtick.dev.confirmReturn"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.phase == .waiting else { return }
                Probe.log("devDriver: confirmReturn")
                self.confirmReturn()
            }
        }
        center.addObserver(forName: .init("healthtick.dev.dump"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.overlayManager.probeDumpPanelFrame(context: String(describing: self.phase))
            }
        }
        for mode in ["low", "high"] {
            center.addObserver(forName: .init("healthtick.dev.corrupt\(mode.capitalized)"), object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.overlayManager.probeCorruptPanelFrame(mode: mode)
                }
            }
        }
        center.addObserver(forName: .init("healthtick.dev.reset"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                Probe.log("devDriver: reset")
                self?.reset()
            }
        }
    }

    private var normalBreakSeconds: Int {
        guard let slot = planSlot, let block = slot.block else { return config.breakSeconds }
        return block.work ? slot.nextBreak ?? config.breakSeconds : block.duration
    }

    private func openSession() {
        currentSessionId = db.startSession(workMinutes: currentSessionWorkConfig,
                                           breakSeconds: normalBreakSeconds, dailyGoal: config.dailyGoal)
    }

    private func resumePlan(at now: Date) {
        timer?.invalidate()
        if phase == .alerting || phase == .breaking || phase == .waiting {
            cancelAlertSoundBurst()
            overlayManager.hideAll()
        }
        if let id = currentSessionId {
            if phase == .breaking {
                db.endSessionBreak(sessionId: id, actualSeconds: breakStartDate.map { Int(now.timeIntervalSince($0)) }, skipped: false)
            } else if phase != .waiting {
                db.endWork(sessionId: id)
            }
            currentSessionId = nil
        }
        isPlanGap = false
        phase = .paused
        checkQuietHours()
        if !isInQuietHours { startWork(at: now) }
        refreshStats()
    }

    func startWork(at now: Date = Date()) {
        goalAutoStopped = false
        preBreakNoticeFired = false
        snoozeActive = false
        isPlanGap = false
        planSlot = config.planSlot(at: now)
        if let slot = planSlot, currentActiveQuietReasons(at: now).subtracting(skippedQuietReasons).isEmpty {
            targetTime = slot.until
            remainingSeconds = max(1, Int(ceil(slot.until.timeIntervalSince(now))))
            if slot.block == nil || (slot.block?.work == false && handledBreakUntil == slot.until) {
                phase = .paused
                isPlanGap = true
                pausedPhase = nil
                currentSessionId = nil
                saveTimerState()
                startTicking()
                return
            }
            if slot.block?.work == false {
                // A rest can stand alone when its work block was removed.
                currentSessionWorkConfig = 0
                openSession()
                onWorkDone()
                return
            }
            currentSessionWorkConfig = (remainingSeconds + 59) / 60
        } else {
            planSlot = nil
            currentSessionWorkConfig = config.workMinutes
            remainingSeconds = workDurationSeconds
            targetTime = now.addingTimeInterval(Double(remainingSeconds))
        }
        phase = .working
        currentWorkTotalSeconds = remainingSeconds
        openSession()
        saveTimerState()
        startTicking()
    }

    private func startTicking() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor [weak self] in self?.tick() }
        }
    }

    private func tick(at now: Date = Date()) {
        if let slot = planSlot, now >= slot.until, !isPlanGap,
           (snoozeActive || phase != .working), config.planSlot(at: now)?.block == nil {
            resumePlan(at: now)
            return
        }
        guard phase == .working || isPlanGap else { return }
        let oldVal = remainingSeconds
        let interval = targetTime.timeIntervalSince(now)
        let newVal = max(0, Int(planSlot == nil ? interval : ceil(interval)))
        if newVal != remainingSeconds {
            remainingSeconds = newVal
        }
        if isPlanGap {
            if newVal == 0 { resumePlan(at: now) }
            return
        }
        if planSlot != nil && newVal == 0 && !snoozeActive {
            let next = config.planSlot(at: now)
            if next?.block?.work == false && next?.until != handledBreakUntil {
                planSlot = next
                onWorkDone()
            } else {
                resumePlan(at: now)
            }
            return
        }
        maybeFirePreBreakNotice(oldVal: oldVal, newVal: newVal)
        // Refresh work minutes every 60 seconds
        if Date().timeIntervalSince(lastWorkMinutesRefresh) >= 60 {
            let dbMinutes = db.todayWorkMinutes()
            let sessionMinutes = currentSessionWorkMinutes
            todayWorkMinutes = dbMinutes + sessionMinutes
            // Sync today's entry in week work data for the chart
            let today = Database.todayString()
            if let idx = weekWorkData.firstIndex(where: { $0.0 == today }) {
                weekWorkData[idx].1 = dbMinutes + sessionMinutes
            }
            lastWorkMinutesRefresh = Date()
        }
        if remainingSeconds <= 0 {
            onWorkDone()
        }
    }

    // MARK: - Pre-Break Notice (issue #34)

    /// Set once the heads-up fired for the current work session so it never
    /// repeats; startWork() resets it for the next session.
    private var preBreakNoticeFired = false

    /// Fire the pre-break heads-up when the countdown CROSSES the configured
    /// lead threshold (from above it to at/below it). Crossing detection — not
    /// `remaining <= lead` — so a lead longer than the whole work session never
    /// fires at work start, and a session restored below the threshold doesn't
    /// re-announce. `newVal > 0` skips the pointless case where the crossing
    /// tick IS the break tick (e.g. after a long sleep the countdown jumps
    /// straight to 0 — the real alert shows in the same tick).
    private func maybeFirePreBreakNotice(oldVal: Int, newVal: Int) {
        guard config.preBreakNoticeEnabled, !preBreakNoticeFired else { return }
        if planSlot != nil && planSlot?.nextBreak == nil { return }
        let lead = upcomingBreakIsLong ? config.preBreakNoticeLongSeconds : config.preBreakNoticeSeconds
        guard lead > 0, oldVal > lead, newVal <= lead, newVal > 0 else { return }
        preBreakNoticeFired = true
        Probe.log("preBreakNotice fired: \(newVal)s before \(upcomingBreakIsLong ? "long" : "normal") break")
        PreBreakNotifier.shared.send(
            secondsUntilBreak: newVal,
            isLong: upcomingBreakIsLong,
            soundEnabled: config.soundEnabled
        )
    }

    // MARK: - Work Done -> Alert

    private func onWorkDone() {
        snoozeActive = false
        if let slot = planSlot, slot.block?.work == false {
            handledBreakUntil = slot.until
            startTicking()
        }
        currentReminder = config.reminders.randomElement() ?? L.defaultBreakReminder
        playAlertSound()

        if config.breakConfirm {
            Probe.log("onWorkDone -> alerting")
            phase = .alerting
            remainingSeconds = 0
            saveTimerState()
            overlayManager.showAlert()
        } else {
            startBreak()
        }
    }

    func confirmBreak() {
        Probe.log("confirmBreak position=\(config.breakPosition.rawValue)")
        cancelAlertSoundBurst()
        // menuWindow mode keeps the pinned panel — it morphs to the countdown
        // in place; other modes close it deterministically (force) before
        // showing their own break UI: a soft dismiss is a no-op on an
        // auto-popped panel and left it standing next to the break window
        // (issue #24 final round).
        if config.breakPosition != .menuWindow {
            overlayManager.dismissMenuPanel(force: true)
        }
        startBreak()
    }

    /// The alert's other exit: skip this break outright and go straight back to
    /// work (issue #33). Before this, the only way out was to confirm the break
    /// and then triple-click the emergency skip inside it — an escape hatch used
    /// as a daily route. The break is still booked as skipped, so the cost of
    /// skipping stays where it belongs: the record and the menu-bar warning,
    /// not the user's fingers. The 3-click skip during a running break is
    /// untouched.
    func skipBreakFromAlert() {
        guard phase == .alerting else { return }
        Probe.log("skipBreakFromAlert position=\(config.breakPosition.rawValue)")
        cancelAlertSoundBurst()
        overlayManager.hide()

        if let sid = currentSessionId {
            // Close the work leg too: startBreak() normally does this, and it is
            // what today's work minutes are computed from — skipping past it
            // would leave work_end NULL and the session counted as an orphan.
            db.endWork(sessionId: sid)
            // Write both break ends so the row reads like every other break
            // record; actual_seconds = 0 is what marks it as never taken.
            db.startSessionBreak(sessionId: sid)
            db.endSessionBreak(sessionId: sid, actualSeconds: 0, skipped: true)
        }
        todaySkipCount = db.todaySkipCount()

        startWork()
    }

    // MARK: - Snooze (issue #35)

    /// True while an already-due break is postponed and the short snooze
    /// countdown is running in the .working phase. Kept as its own flag (not a
    /// new phase) so every working-phase behavior — tick, quiet hours, pause —
    /// applies unchanged; only persistence, the session-minutes estimate and
    /// the phase label need to know the countdown isn't real work time.
    private(set) var snoozeActive = false

    /// The alert's third exit (issue #35): the user intends to take the break,
    /// just not right now (meeting, presentation). Re-arms the work countdown
    /// for a few minutes and re-alerts; unlike skipBreakFromAlert nothing is
    /// booked — no skipped record, no skip-count increment, the session stays
    /// open exactly as if the alert were still on screen.
    func snoozeBreakFromAlert(minutes: Int) {
        guard phase == .alerting else { return }
        Probe.log("snoozeBreakFromAlert minutes=\(minutes) position=\(config.breakPosition.rawValue)")
        cancelAlertSoundBurst()
        overlayManager.hide()

        snoozeActive = true
        phase = .working
        targetTime = Date().addingTimeInterval(Double(minutes * 60))
        remainingSeconds = minutes * 60
        saveTimerState()
        startTicking()
    }

    // MARK: - Break

    /// Whether the break that ends the CURRENT work session will be a long one.
    /// Single source of truth shared by startBreak and the pre-break notice, so
    /// the heads-up always announces the same break type that actually starts.
    var upcomingBreakIsLong: Bool {
        config.longBreakEnabled && config.longBreakInterval > 0
            && completedCycles > 0 && completedCycles % config.longBreakInterval == 0
    }

    private func startBreak() {
        phase = .breaking
        if planSlot == nil { timer?.invalidate() }  // A plan still watches for the next gap.
        breakWarning = ""
        breakSkipCount = 0
        breakStartDate = Date()
        currentBreakActivity = breakActivities.randomElement()
        currentReminder = config.reminders.randomElement()
        let secs = upcomingBreakIsLong ? config.longBreakSeconds : normalBreakSeconds
        remainingSeconds = secs
        currentBreakTotalSeconds = secs

        if let sid = currentSessionId {
            db.endWork(sessionId: sid)
            db.startSessionBreak(sessionId: sid)
        }

        if config.breakPosition == .menuWindow {
            overlayManager.showMenuBreak(seconds: secs)
        } else {
            overlayManager.dismissMenuPanel(force: true)
            overlayManager.show(seconds: secs)
        }
    }

    private func onBreakDone() {
        Probe.log("onBreakDone -> waiting")
        phase = .waiting
        remainingSeconds = 0
        breakWarning = ""
        // The break UI (pinned menu panel or floating card) persists across
        // breaking → waiting and morphs to the waiting body — but the pinned
        // menu panel keeps its stale (taller) frame across the morph, because
        // SwiftUI defers all view-layer callbacks on auto-popped panels
        // (issue #9: transparent gap below the shorter waiting card). Repair
        // its frame explicitly; no-op for floating/fullscreen break windows.
        overlayManager.menuPanelContentDidChange()

        let actualSeconds: Int?
        if let start = breakStartDate {
            actualSeconds = Int(Date().timeIntervalSince(start))
        } else {
            actualSeconds = nil
        }
        if let sid = currentSessionId {
            db.endSessionBreak(sessionId: sid, actualSeconds: actualSeconds, skipped: false)
        }

        completedCycles += 1

        let oldStreak = maxStreak
        let oldTotal = totalCount
        db.addRecord()
        refreshStats()
        pendingBadge = detectNewBadge(oldStreak: oldStreak, oldTotal: oldTotal)
    }

    private var pendingBadge: Badge?

    /// Completes a break that the user took before the app's due reminder.
    func markBreakCompleted() {
        guard phase == .alerting else { return }
        Probe.log("markBreakCompleted phase=\(phase.rawValue)")
        timer?.invalidate()
        cancelAlertSoundBurst()
        overlayManager.hide()

        if let sid = currentSessionId {
            db.endWork(sessionId: sid)
            db.startSessionBreak(sessionId: sid)
            db.endSessionBreak(sessionId: sid, actualSeconds: nil, skipped: false)
        }

        completedCycles += 1
        let oldStreak = maxStreak
        let oldTotal = totalCount
        db.addRecord()
        refreshStats()
        let badge = detectNewBadge(oldStreak: oldStreak, oldTotal: oldTotal)
        currentSessionId = nil
        breakStartDate = nil

        if config.autoPauseOnGoal && todayDone >= config.dailyGoal {
            goalAutoStopped = true
            phase = .paused
            remainingSeconds = 0
            saveTimerState()
        } else {
            startWork()
        }

        if let badge {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.showBadgeCelebration(badge)
            }
        }
    }

    func confirmReturn() {
        overlayManager.hide()
        let badge = pendingBadge
        pendingBadge = nil

        if config.autoPauseOnGoal && todayDone >= config.dailyGoal {
            // Goal reached — show off-duty UI (like quiet hours)
            currentSessionId = nil
            goalAutoStopped = true
            phase = .paused
            remainingSeconds = 0
            timer?.invalidate()
            saveTimerState()
        } else {
            startWork()
        }

        if let badge {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.showBadgeCelebration(badge)
            }
        }
    }


    // MARK: - Pause / Reset

    func togglePause() {
        if phase == .paused, let prev = pausedPhase {
            // Don't allow manual resume during quiet hours
            if isInQuietHours { return }
            if !config.eyeCareMode {
                pausedPhase = nil
                resumePlan(at: Date())
                return
            }
            phase = prev
            pausedPhase = nil
            targetTime = Date().addingTimeInterval(Double(pausedRemaining))
            remainingSeconds = pausedRemaining
            startTicking()
            saveTimerState()
        } else if phase == .working || phase == .breaking {
            pausedRemaining = remainingSeconds
            pausedPhase = phase
            phase = .paused
            timer?.invalidate()
            saveTimerState()
        }
    }

    func manualBreak() {
        guard phase == .working else { return }
        timer?.invalidate()
        cancelAlertSoundBurst()

        // End current work session so worked time is recorded
        if let sid = currentSessionId {
            db.endWork(sessionId: sid)
        }

        startBreak()
    }

    func reset() {
        timer?.invalidate()
        cancelAlertSoundBurst()
        overlayManager.hide()
        pausedPhase = nil
        autoQuietPaused = false

        // Close current session so its work time is not lost
        if let sid = currentSessionId {
            db.endWork(sessionId: sid)
            currentSessionId = nil
        }

        isInQuietHours = false
        startWork()
        checkQuietHours()
    }

    // MARK: - Screen Lock Reset

    private func handleScreenUnlock() {
        guard config.resetOnScreenLock else { return }
        guard let lockTime = screenLockTime else { return }
        screenLockTime = nil

        let elapsed = Date().timeIntervalSince(lockTime)
        guard elapsed >= 10 else { return }

        // Don't interfere with manual pause or quiet hours
        guard phase != .paused else { return }

        timer?.invalidate()
        cancelAlertSoundBurst()
        overlayManager.hide()

        if let sid = currentSessionId {
            db.endWork(sessionId: sid)
            currentSessionId = nil
        }

        startWork()
        checkQuietHours()
    }

    // MARK: - Stats

    func refreshStats() {
        todayDone = db.todayCount()
        currentStreak = db.streakDays(goal: config.dailyGoal)
        maxStreak = db.maxStreakDays(goal: config.dailyGoal)
        weekData = db.recent7DaysCounts()
        totalCount = db.totalCount()
        todayWorkMinutes = db.todayWorkMinutes() + currentSessionWorkMinutes
        weekWorkData = db.recent7DaysWorkMinutes()
        todaySkipCount = db.todaySkipCount()
        // Add current session's contribution to today's entry in week data
        if currentSessionWorkMinutes > 0 {
            let today = Database.todayString()
            if let idx = weekWorkData.firstIndex(where: { $0.0 == today }) {
                weekWorkData[idx].1 += currentSessionWorkMinutes
            }
        }
    }

    /// Accurate work minutes for the current in-progress session, calculated from timer state
    private var currentSessionWorkMinutes: Int {
        guard currentSessionId != nil else { return 0 }
        // While snoozing, remainingSeconds counts the snooze — not work left —
        // so the formula below would read as a 5-minute rollback. The session
        // has reached its full configured length (the alert already fired),
        // which is also what the DB books at endWork (elapsed capped at
        // work_minutes).
        if snoozeActive { return currentSessionWorkConfig }
        if phase == .working {
            return max(0, currentWorkTotalSeconds - remainingSeconds) / 60
        } else if phase == .paused, pausedPhase == .working {
            return max(0, currentWorkTotalSeconds - pausedRemaining) / 60
        }
        return 0
    }

    private func detectNewBadge(oldStreak: Int, oldTotal: Int) -> Badge? {
        for badge in allBadges {
            if maxStreak >= badge.days && oldStreak < badge.days { return badge }
        }
        for badge in allTotalBadges {
            if totalCount >= badge.days && oldTotal < badge.days { return badge }
        }
        return nil
    }

    private var celebrationWindow: NSPanel?
    private var celebrationId: UUID?

    func showBadgeCelebration(_ badge: Badge) {
        // Close existing
        celebrationWindow?.orderOut(nil)
        celebrationWindow = nil
        celebrateBadge = nil
        celebrationId = nil

        // Small delay if replacing, so the old one visually clears
        let delay: Double = 0.1
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.doShowCelebration(badge)
        }
    }

    private func doShowCelebration(_ badge: Badge) {
        let thisId = UUID()
        celebrationId = thisId
        celebrateBadge = badge
        playSound("Glass")

        guard let screen = NSScreen.main else { return }
        let w: CGFloat = 420
        let h: CGFloat = 500
        let x = screen.visibleFrame.midX - w / 2
        let y = screen.visibleFrame.midY - h / 2

        let panel = NSPanel(
            contentRect: NSMakeRect(x, y, w, h),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = false

        let dismissAction = { [weak self] in
            // Only dismiss if this is still the active celebration
            guard self?.celebrationId == thisId else { return }
            self?.celebrationWindow?.orderOut(nil)
            self?.celebrationWindow = nil
            self?.celebrateBadge = nil
            self?.celebrationId = nil
        }

        let view = BadgeCelebrationView(badge: badge, onDismiss: dismissAction)

        let hostingView = NSHostingView(rootView: view)
        hostingView.frame = NSMakeRect(0, 0, w, h)
        panel.contentView!.addSubview(hostingView)
        panel.orderFront(nil)

        celebrationWindow = panel
    }

    var showRestartPrompt = false
    var suppressNextRestartPrompt = false

    private func scheduleAutoSave() {
        autoSaveTimer?.invalidate()
        autoSaveTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.autoSave(self.config)
            }
        }
    }

    private func autoSave(_ newConfig: AppConfig) {
        guard let old = lastSavedConfig, newConfig != old else { return }
        db.saveConfig(newConfig)
        // Switching the rest window to menuWindow mid-session: the panel may
        // not exist yet (never clicked this session) — warm it up now so the
        // next alert has something to pin.
        if newConfig.breakPosition == .menuWindow && old.breakPosition != .menuWindow {
            overlayManager.warmUpMenuPanelIfNeeded()
        }
        // Only refresh stats when goal changes (affects streak/progress display)
        if newConfig.dailyGoal != old.dailyGoal {
            refreshStats()
        }
        lastSavedConfig = newConfig

        if newConfig.language != old.language {
            L.lang = newConfig.language
        }
        if newConfig.appearance != old.appearance {
            Self.applyAppearance(newConfig.appearance)
        }

        if suppressNextRestartPrompt || planSlot != nil {
            suppressNextRestartPrompt = false
            restartPromptTimer?.invalidate()
        } else if !isInQuietHours &&
           ((newConfig.workMinutes != old.workMinutes && (phase == .working || phase == .paused)) ||
            (newConfig.breakSeconds != old.breakSeconds && phase == .breaking)) {
            // Delay prompt so rapid edits (typing, stepper clicks) don't spam it
            restartPromptTimer?.invalidate()
            restartPromptTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.showRestartPrompt = true
                }
            }
        }

        let hoursChanged = newConfig.quietHours != old.quietHours ||
            newConfig.workHoursEnabled != old.workHoursEnabled || newConfig.workStartTime != old.workStartTime ||
            newConfig.workEndTime != old.workEndTime
        if hoursChanged || newConfig.workDays != old.workDays ||
           newConfig.holidaySyncEnabled != old.holidaySyncEnabled ||
           newConfig.holidayCalendar != old.holidayCalendar ||
           newConfig.holidayCalendarNames != old.holidayCalendarNames {
            checkQuietHours()
        }

        if hoursChanged || newConfig.dayPlan != old.dayPlan || newConfig.defaultRhythm != old.defaultRhythm {
            reconcilePlan()
        }

        if newConfig.shortcutEnabled != old.shortcutEnabled ||
           newConfig.shortcutKeyCode != old.shortcutKeyCode ||
           newConfig.shortcutModifiers != old.shortcutModifiers {
            setupShortcutMonitors()
        }
    }

    private func reconcilePlan() {
        guard !isInQuietHours, !goalAutoStopped, phase != .paused || isPlanGap else { return }
        let now = Date()
        let next = config.planSlot(at: now)
        guard next != nil || planSlot != nil else { return }
        // Earlier rounds may be renumbered without changing the active interval.
        if next?.block?.work == planSlot?.block?.work, next?.block?.start == planSlot?.block?.start,
           next?.until == planSlot?.until {
            planSlot = next
        } else {
            resumePlan(at: now)
        }
    }

    /// Wipes the records. Deleting the rows alone isn't enough: `currentSessionId`
    /// would still point at a session row that no longer exists (the in-progress
    /// cycle would book its work into a deleted row at endWork), and
    /// `currentSessionWorkMinutes` reads off the timer rather than the DB, so
    /// today's and this week's work minutes would keep counting the current cycle
    /// after a reset that is supposed to zero everything.
    func resetAllRecords() {
        db.resetAllData()
        clearOffWorkSchedule()
        refreshOffWorkSchedule()
        currentSessionId = nil
        completedCycles = 0
        refreshStats()
        Probe.log("resetAllRecords -> today=\(todayDone) streak=\(currentStreak) max=\(maxStreak) total=\(totalCount) workMin=\(todayWorkMinutes) weekWork=\(weekWorkData.map(\.1))")
    }

    /// An import writes straight to the DB, so pull it back into memory — otherwise
    /// the stale in-memory config would autosave right over what was just imported.
    func reloadAfterImport(configChanged: Bool) {
        if configChanged {
            config = db.loadConfig()
            lastSavedConfig = config
            L.lang = config.language
            Self.applyAppearance(config.appearance)
            setupShortcutMonitors()
            checkQuietHours()
            reconcilePlan()
            if config.breakPosition == .menuWindow {
                overlayManager.warmUpMenuPanelIfNeeded()
            }
        }
        refreshStats()
    }

    func resetToDefaults() {
        db.resetConfig()
        config = db.loadConfig()
        lastSavedConfig = config
        L.lang = config.language
        timer?.invalidate()
        cancelAlertSoundBurst()
        overlayManager.hide()
        pausedPhase = nil
        // Close current session so its work time is not lost
        if let sid = currentSessionId {
            db.endWork(sessionId: sid)
            currentSessionId = nil
        }
        startWork()
        refreshStats()
    }

    func restartCurrentPhase() {
        timer?.invalidate()
        cancelAlertSoundBurst()
        overlayManager.hide()
        pausedPhase = nil
        // Close current session so its work time is not lost
        if let sid = currentSessionId {
            db.endWork(sessionId: sid)
            currentSessionId = nil
        }
        startWork()
        checkQuietHours()
    }

    // MARK: - Helpers

    var formattedTime: String {
        let m = remainingSeconds / 60
        let s = remainingSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    var phaseIcon: String {
        switch phase {
        case .working: return "🟢"
        case .alerting, .breaking: return "🟡"
        case .waiting: return "🔴"
        case .paused: return "⏸"
        }
    }

    var phaseLabel: String {
        switch phase {
        case .working: return snoozeActive ? L.phaseSnoozed : L.phaseWorking
        case .alerting: return L.phaseAlerting
        case .breaking: return L.phaseBreaking
        case .waiting: return L.phaseWaiting
        case .paused: return isPlanGap ? L.planFree : L.phasePaused
        }
    }

    var goalProgress: Double {
        Double(min(todayDone, config.dailyGoal)) / Double(config.dailyGoal)
    }

    var encourageText: String {
        let gap = db.daysSinceLastGoal(goal: config.dailyGoal)
        if gap == 0 { return L.encourageGoalMet }
        if gap == -1 { return L.encourageNoRecord }
        if gap == 1 { return L.encourageYesterday }
        if gap <= 3 { return L.encourageGapShort(gap) }
        return L.encourageGapLong(gap)
    }

    var earnedBadge: Badge? {
        allBadges.last(where: { maxStreak >= $0.days })
    }

    var nextBadge: Badge? {
        allBadges.first(where: { maxStreak < $0.days })
    }

    private static let alertSoundRepeatInterval: TimeInterval = 0.5

    private func cancelAlertSoundBurst() {
        alertSoundBurstToken = UUID()
    }

    /// Reminder sound when work ends; plays `alertSoundRepeatCount` times with a short gap.
    func playAlertSound() {
        guard config.soundEnabled else { return }
        playSoundBurst(
            soundName: config.alertSound,
            repeatCount: config.alertSoundRepeatCount,
            requireSoundEnabled: true
        )
    }

    /// Settings preview: always plays the given sound/count (row toggle already on).
    func previewSoundBurst(soundName: String, repeatCount: Int) {
        playSoundBurst(soundName: soundName, repeatCount: repeatCount, requireSoundEnabled: false)
    }

    private func playSoundBurst(soundName: String, repeatCount: Int, requireSoundEnabled: Bool) {
        if requireSoundEnabled && !config.soundEnabled { return }
        cancelAlertSoundBurst()
        let token = alertSoundBurstToken
        let count = min(max(repeatCount, 1), 10)

        for index in 0..<count {
            let delay = Self.alertSoundRepeatInterval * TimeInterval(index)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, self.alertSoundBurstToken == token else { return }
                if requireSoundEnabled && !self.config.soundEnabled { return }
                self.playSoundOnce(soundName: soundName)
            }
        }
    }

    /// Each play uses a fresh NSSound instance — `NSSound(named:)` is shared and rapid replays can be dropped.
    private func playSoundOnce(soundName: String) {
        let path = "/System/Library/Sounds/\(soundName).aiff"
        if FileManager.default.fileExists(atPath: path),
           let sound = NSSound(contentsOf: URL(fileURLWithPath: path), byReference: false) {
            sound.play()
        } else {
            NSSound(named: soundName)?.play()
        }
    }

    func playSound(_ name: String? = nil) {
        guard config.soundEnabled else { return }
        NSSound(named: name ?? config.alertSound)?.play()
    }

    func playBreakDetectSound() {
        guard config.breakDetectSound else { return }
        NSSound(named: config.breakDetectSoundName)?.play()
    }

    func skipBreakClicked() {
        lastSkipClickTime = Date()
        breakSkipCount += 1
        if breakSkipCount >= breakSkipNeeded {
            forceEndBreak()
        }
    }

    func forceEndBreak() {
        guard phase == .breaking else { return }
        timer?.invalidate()
        cancelAlertSoundBurst()
        breakWarning = ""
        overlayManager.hide()

        let actualSeconds: Int?
        if let start = breakStartDate {
            actualSeconds = Int(Date().timeIntervalSince(start))
        } else {
            actualSeconds = nil
        }
        if let sid = currentSessionId {
            db.endSessionBreak(sessionId: sid, actualSeconds: actualSeconds, skipped: true)
        }
        todaySkipCount = db.todaySkipCount()

        startWork()
    }

    // MARK: - Day Change

    /// Day changed — treat as a completely fresh start.
    /// All previous state (timers, sessions, overlays, quiet hours) is wiped.
    private func handleDayChange() {
        lastActiveDate = Database.todayString()
        dismissOffWorkSummary()

        // 1. Stop all timers
        timer?.invalidate()
        cancelAlertSoundBurst()

        // 2. Dismiss all overlays immediately
        overlayManager.hideAll()

        // 3. Force phase to neutral before any UI can render stale state
        phase = .paused

        // 4. Clear all break / alerting / waiting state
        pausedPhase = nil
        autoQuietPaused = false
        breakWarning = ""
        breakSkipCount = 0
        completedCycles = 0
        currentBreakActivity = nil
        currentReminder = nil
        pendingBadge = nil
        breakStartDate = nil

        // 5. Close orphan session from previous day (e.g. alerting when lid closed)
        if let sid = currentSessionId {
            db.endWork(sessionId: sid)
            currentSessionId = nil
        }
        db.closeOrphanSessions(beforeDate: Database.todayString())

        // 6. Reset overtime, quiet hours, goal auto-stop
        goalAutoStopped = false
        skippedQuietReasons.removeAll()
        isInQuietHours = false
        stopQuietCountdown()

        // 7. Clear persisted timer state
        db.clearTimerState()

        // 8. Refresh stats for the new day, then start fresh
        refreshStats()
        startWork()
        checkQuietHours()
    }

    private func checkDayChange() {
        let today = Database.todayString()
        if today != lastActiveDate {
            handleDayChange()
        }
    }

    // MARK: - Quiet Hours

    private func startQuietCheckTimer() {
        quietCheckTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor [weak self] in
                self?.checkDayChange()
                self?.checkQuietHours()
            }
        }
        checkQuietHours()
    }

    func resumeFromGoalStop() {
        goalAutoStopped = false
        startWork()
    }

    /// Compute a set of string identifiers for all currently active quiet reasons.
    private func currentActiveQuietReasons(at now: Date = Date()) -> Set<String> {
        var reasons: Set<String> = []

        if !config.isWorkDay(at: now) {
            reasons.insert("non_work_day")
        }
        for period in config.quietHours where period.isActive(at: now) {
            reasons.insert("qh:\(period.start)-\(period.end)")
        }
        if config.workHoursEnabled {
            let workPeriod = QuietHourPeriod(start: config.workStartTime, end: config.workEndTime)
            if !workPeriod.isActive(at: now) {
                reasons.insert("outside_work_hours")
            }
        }
        return reasons
    }

    func activateOvertime() {
        // Skip only the currently active quiet reasons
        let reasons = currentActiveQuietReasons()
        skippedQuietReasons.formUnion(reasons)
        if isInQuietHours {
            isInQuietHours = false
            stopQuietCountdown()
            autoQuietPaused = false

            startWork()
        }
    }

    private func checkQuietHours() {
        let activeReasons = currentActiveQuietReasons()

        // Remove skipped reasons that are no longer active (the period ended)
        skippedQuietReasons = skippedQuietReasons.intersection(activeReasons)

        // Pause only if there are active reasons the user hasn't skipped
        let nonSkippedReasons = activeReasons.subtracting(skippedQuietReasons)
        let shouldPause = !nonSkippedReasons.isEmpty

        if shouldPause && !isInQuietHours {
            isInQuietHours = true
            if planSlot != nil {
                timer?.invalidate()
                planSlot = nil
                isPlanGap = false
            }
            if phase == .breaking {
                // End break cleanly without creating a new session
                timer?.invalidate()
                cancelAlertSoundBurst()
                breakWarning = ""
                overlayManager.hide()
                let actualSeconds: Int?
                if let start = breakStartDate {
                    actualSeconds = Int(Date().timeIntervalSince(start))
                } else {
                    actualSeconds = nil
                }
                if let sid = currentSessionId {
                    db.endSessionBreak(sessionId: sid, actualSeconds: actualSeconds, skipped: false)
                    currentSessionId = nil
                }
                phase = .paused
                autoQuietPaused = true
            }
            if phase == .alerting {
                cancelAlertSoundBurst()
                overlayManager.hideAll()
                phase = .paused
                autoQuietPaused = true
            }
            if phase == .waiting {
                overlayManager.hideAll()
                pendingBadge = nil
                phase = .paused
                autoQuietPaused = true
            }
            if phase == .working {
                timer?.invalidate()
                if let sid = currentSessionId {
                    db.endWork(sessionId: sid)
                    currentSessionId = nil
                }
                phase = .paused
                autoQuietPaused = true
            }
            startQuietCountdown()
        } else if !shouldPause && isInQuietHours {
            isInQuietHours = false
            stopQuietCountdown()
            autoQuietPaused = false
    
            startWork()
        }

        if isInQuietHours {
            updateQuietRemaining()
        }

        // Present after any quiet-hours transition has finished closing break windows.
        refreshOffWorkSchedule()
    }

    // MARK: - Off-Work Summary

    private func clearOffWorkSchedule() {
        workInput.stop()
        offWorkDeadlineTimer?.invalidate()
        offWorkDeadlineTimer = nil
        offWorkSchedule = nil
        dismissOffWorkSummary()
    }

    private func refreshOffWorkSchedule() {
        guard config.tracksWorkStart else {
            if offWorkSchedule != nil { clearOffWorkSchedule() }
            return
        }
        let now = Date()
        if offWorkSchedule?.day.start != Calendar.current.startOfDay(for: now) {
            let enabledAt = offWorkSchedule?.enabledAt
            clearOffWorkSchedule()
            offWorkSchedule = OffWorkSchedule(db: db, now: now, enabledAt: enabledAt)
        }
        if let schedule = offWorkSchedule, schedule.todayStart == nil, !workInput.isListening {
            workInput.start(since: max(schedule.day.start, schedule.enabledAt)) { [weak self] input in
                guard let self else { return true }
                self.offWorkSchedule?.recordInput(at: input)
                guard self.todayWorkStart != nil else { return false }
                self.refreshOffWorkSchedule()
                return true
            }
        }

        if !isPreview, let start = offWorkSchedule?.claimDueReminder(at: now, config: config) {
            showOffWorkSummary(for: start)
        }
        guard let schedule = offWorkSchedule else { return }
        let next = schedule.nextReminder(config: config)?.deadline
        let fire = min(next ?? schedule.day.end, schedule.day.end)
        guard fire > now, offWorkDeadlineTimer?.fireDate != fire else { return }
        offWorkDeadlineTimer?.invalidate()
        let timer = Timer(fire: fire, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.offWorkDeadlineTimer = nil
                self?.checkDayChange()
                self?.checkQuietHours()
            }
        }
        offWorkDeadlineTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func showOffWorkSummary(for start: Date) {
        let isToday = Calendar.current.isDateInToday(start)
        let date = Database.dateFmt().string(from: start)
        offWorkSummary = OffWorkSummaryData(
            workMinutes: db.workMinutesForDate(date) + (isToday ? currentSessionWorkMinutes : 0),
            breakCount: isToday ? todayDone : db.countForDate(date),
            isToday: isToday
        )
        setupShortcutMonitors()
        playAlertSound()
        overlayManager.showOffWorkSummary()

        offWorkSummaryTimer?.invalidate()
        offWorkSummaryTimer = Timer.scheduledTimer(withTimeInterval: 25, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in self?.dismissOffWorkSummary() }
        }
    }

    /// Dismiss the off-work summary (button tap or 25s auto-dismiss) and tear down its popup.
    func dismissOffWorkSummary() {
        guard offWorkSummary != nil else { return }
        offWorkSummaryTimer?.invalidate()
        offWorkSummaryTimer = nil
        offWorkSummary = nil
        setupShortcutMonitors()
        // A duration-based reminder can overlap an active break. Its window and
        // countdown must survive dismissal of the summary displayed in that card.
        if phase == .alerting || phase == .breaking || phase == .waiting {
            overlayManager.menuPanelContentDidChange()
        } else {
            overlayManager.hideAll()
        }
    }

    // MARK: - Quiet Countdown

    private func startQuietCountdown() {
        quietCountdownTimer?.invalidate()
        updateQuietRemaining()
        // Update every 30s — quiet hours last hours, second-level precision is unnecessary
        // and avoids triggering a full MenuView redraw every second via @Published.
        quietCountdownTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor [weak self] in
                guard let self, self.isInQuietHours else { return }
                self.updateQuietRemaining()
                if self.quietRemainingSeconds <= 0 {
                    self.checkQuietHours()
                }
            }
        }
    }

    private func stopQuietCountdown() {
        quietCountdownTimer?.invalidate()
        quietCountdownTimer = nil
        quietRemainingSeconds = 0
    }

    private func updateQuietRemaining() {
        let cal = Calendar.current
        let now = Date()
        var endDates: [Date] = []

        // Check quiet hour periods
        for period in config.quietHours where period.isActive(at: now) {
            if let endDate = period.endDate(from: now) {
                endDates.append(endDate)
            }
        }

        // Check work hours (outside work hours = quiet)
        if config.workHoursEnabled && !overtimeActive {
            let workPeriod = QuietHourPeriod(start: config.workStartTime, end: config.workEndTime)
            if !workPeriod.isActive(at: now), let endDate = workPeriod.startDate(from: now) {
                endDates.append(endDate)
            }
        }

        // Check non-work day — ends at midnight
        if !config.isWorkDay(at: now) {
            if let tomorrow = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now)) {
                endDates.append(tomorrow)
            }
        }

        if let nearest = endDates.min() {
            quietRemainingSeconds = max(0, Int(nearest.timeIntervalSince(now)))
        } else {
            quietRemainingSeconds = 0
        }
    }

    var formattedQuietTime: String {
        let h = quietRemainingSeconds / 3600
        let m = (quietRemainingSeconds % 3600) / 60
        let s = quietRemainingSeconds % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    // MARK: - Keyboard Shortcut

    /// (Re)evaluate the system-wide quick-confirm hotkey. Registered ONLY
    /// while a confirmable phase is up: reminders never take keyboard focus
    /// (issue #24), so an in-process monitor missed every keypress typed at
    /// the frontmost app — the hotkey works focus-free, and scoping it to
    /// alerting/waiting keeps the combo usable by other apps the rest of
    /// the time.
    func setupShortcutMonitors() {
        guard config.shortcutEnabled, phase == .alerting || phase == .waiting, !isPreview, offWorkSummary == nil else {
            quickConfirmHotKey.unregister()
            return
        }
        quickConfirmHotKey.register(
            keyCode: config.shortcutKeyCode,
            modifiers: NSEvent.ModifierFlags(rawValue: config.shortcutModifiers),
            action: { [weak self] in self?.handleShortcutAction() }
        )
    }

    private func handleShortcutAction() {
        switch phase {
        case .alerting:
            confirmBreak()
        case .waiting:
            confirmReturn()
        default:
            break
        }
    }

    static func applyAppearance(_ appearance: AppAppearance) {
        switch appearance {
        case .system: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}
