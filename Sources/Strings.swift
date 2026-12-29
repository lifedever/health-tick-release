import Foundation

enum AppLanguage: String, CaseIterable, Equatable {
    case system = "system"
    case zh = "zh"
    case en = "en"

    var displayName: String {
        switch self {
        case .system: return resolved == .zh ? "跟随系统" : "System"
        case .zh: return "中文"
        case .en: return "English"
        }
    }

    var resolved: AppLanguage {
        if self != .system { return self }
        let preferred = Locale.preferredLanguages.first ?? "en"
        return preferred.hasPrefix("zh") ? .zh : .en
    }
}

// MARK: - Localized Strings

struct L {
    static var lang: AppLanguage = .system

    private static var isZh: Bool { lang.resolved == .zh }
    static var isZhAccess: Bool { isZh }

    // MARK: - App General
    static var appName: String { "HealthTick" }
    static var appSubtitle: String { isZh ? "健康打卡" : "Health Check-in" }
    static var appSlogan: String { isZh ? "久坐提醒 · 强制休息 · 习惯养成" : "Sit Reminder · Forced Break · Habit Building" }

    // MARK: - Phases
    static var phaseWorking: String { isZh ? "工作中" : "Working" }
    static var phaseAlerting: String { isZh ? "该休息了！" : "Time to rest!" }
    static var phaseBreaking: String { isZh ? "休息中" : "On Break" }
    static var phaseWaiting: String { isZh ? "等待确认..." : "Waiting..." }
    static var phasePaused: String { isZh ? "已暂停" : "Paused" }

    // MARK: - Menu View
    static var done: String { isZh ? "已完成" : "Done" }
    static var goal: String { isZh ? "目标" : "Goal" }
    static var streak: String { isZh ? "连续" : "Streak" }
    static var pause: String { isZh ? "暂停" : "Pause" }
    static var resume: String { isZh ? "继续" : "Resume" }
    static var resetAction: String { isZh ? "重置" : "Reset" }
    static var manualBreak: String { isZh ? "去休息" : "Break" }
    static var achievements: String { isZh ? "成就" : "Stats" }
    static var help: String { isZh ? "帮助" : "Help" }
    static var settings: String { isZh ? "设置" : "Settings" }
    static var quitApp: String { isZh ? "退出 HealthTick" : "Quit HealthTick" }
    static func updateAvailable(_ ver: String) -> String {
        isZh ? "v\(ver) 可用，点击更新" : "v\(ver) available, click to update"
    }
    static func badgeNext(icon: String, name: String, days: Int) -> (prefix: String, badge: String, mid: String, count: String, suffix: String) {
        if isZh {
            return ("距 ", "\(icon)\(name)", " 还差 ", "\(days)", " 天")
        } else {
            return ("", "\(icon)\(name)", " in ", "\(days)", " days")
        }
    }

    // MARK: - Break Position
    static var posTopRight: String { isZh ? "右上角" : "Top Right" }
    static var posTopLeft: String { isZh ? "左上角" : "Top Left" }
    static var posCenter: String { isZh ? "屏幕中央" : "Center" }
    static var posFullscreen: String { isZh ? "全屏强制" : "Fullscreen" }
    static var posMenuWindow: String { isZh ? "主窗口提醒" : "Menu Window" }

    // MARK: - Break Display Target
    static var displayTargetLabel: String { isZh ? "提醒所在屏幕" : "Reminder Screen" }
    static var displayTargetActive: String { isZh ? "活动的显示器" : "Active display" }
    static var displayTargetAll: String { isZh ? "全部显示器" : "All displays" }
    static var displayTargetSpecific: String { isZh ? "指定显示器" : "Specific display" }
    static func displayTargetDisconnected(_ name: String) -> String {
        isZh ? "已断开（\(name)）" : "Disconnected (\(name))"
    }
    static var displayTargetUnknownName: String { isZh ? "未知显示器" : "Unknown display" }

    // MARK: - Break Overlay
    static var breakTimeTitle: String { isZh ? "休息时间" : "Break Time" }
    static var breakLeaveMsg: String { isZh ? "请离开电脑，起来走走" : "Please leave the computer and take a walk" }
    static var breakFloatMsg: String { isZh ? "起来走走，休息一下" : "Stand up and take a break" }
    static var breakDetectedPause: String { isZh ? "检测到操作，倒计时已暂停" : "Activity detected, countdown paused" }
    static func skipButton(_ current: Int, _ total: Int) -> String {
        isZh ? "跳过 (\(current)/\(total))" : "Skip (\(current)/\(total))"
    }

    // MARK: - Pre-Break Notice
    static func preBreakNoticeTitle(_ duration: String, isLong: Bool) -> String {
        if isLong {
            return isZh ? "☕️ \(duration)后进入长休息" : "☕️ Long break in \(duration)"
        }
        return isZh ? "⏳ \(duration)后进入休息" : "⏳ Break in \(duration)"
    }
    static var preBreakNoticeBody: String { isZh ? "💾 记得保存手头的工作，准备起身活动一下～ 🧘" : "💾 Save your work and get ready to stretch 🧘" }
    static var preBreakNotice: String { isZh ? "休息前通知" : "Pre-break Notification" }
    static var preBreakNoticeDesc: String { isZh ? "休息提醒弹出前，先发送系统通知，留出时间保存手头工作" : "Sends a system notification before the break reminder, so you have time to save your work" }
    static var preBreakNoticeLead: String { isZh ? "普通休息提前通知" : "Notify before normal break" }
    static var preBreakNoticeLeadLong: String { isZh ? "长休息提前通知" : "Notify before long break" }
    static var preBreakNoticeDenied: String { isZh ? "通知权限已被拒绝，请在「系统设置 → 通知」中允许 HealthTick" : "Notifications are denied — allow HealthTick in System Settings → Notifications" }

    // MARK: - Alerts
    static var healthCheckIn: String { isZh ? "健康打卡" : "Health Check-in" }
    static var defaultBreakReminder: String { isZh ? "该休息了" : "Time for a break" }
    static var alertConfirmBreak: String { isZh ? "好的，我去休息" : "OK, I'll take a break" }
    static var alertAlreadyRested: String { isZh ? "我已提前休息" : "I already rested" }
    static var alertSkipBreak: String { isZh ? "这次先不休息" : "Skip this break" }
    static var alertSnoozeLabel: String { isZh ? "几分钟后再休息？" : "Take the break in…" }
    static func alertSnoozeMinutes(_ m: Int) -> String { isZh ? "\(m) 分钟" : "\(m) min" }
    static var phaseSnoozed: String { isZh ? "已延后提醒" : "Snoozed" }
    static var breakOverReturnPrompt: String { isZh ? "休息结束啦！准备好继续工作了吗？" : "Break is over! Ready to get back to work?" }
    static var alertImBack: String { isZh ? "我回来了" : "I'm back" }

    // MARK: - Settings - Tabs
    static var tabGeneral: String { isZh ? "通用" : "General" }
    static var tabSystem: String { isZh ? "通用" : "General" }
    // 原「计划」标签页拆成两个：一屏塞不下计时节奏 + 工作日程，
    // 展开节假日同步后窗口会长到屏幕外（issue #37 的成因之一）
    static var tabRhythm: String { isZh ? "计时" : "Timing" }
    static var tabDayPlan: String { isZh ? "日计划" : "Day Plan" }
    static var tabSchedule: String { isZh ? "作息" : "Hours" }
    static var tabBreak: String { isZh ? "休息" : "Break" }
    static var tabReminders: String { isZh ? "提醒" : "Reminders" }
    static var tabAbout: String { isZh ? "关于" : "About" }

    // MARK: - Day Plan
    static var planAdd: String { isZh ? "增加" : "Add" }
    static var planHint: String {
        isZh ? "所有工作日共用这份计划。时间范围跟随「作息」中的工作时间，纯灰区域暂停计时。" :
            "All workdays share this plan. The timeline follows your work hours. Solid gray areas pause the timer."
    }
    static var planEmpty: String { isZh ? "没有可用时段，请检查「作息」设置。" : "No time available. Check your Hours settings." }
    static var planEyeCare: String { isZh ? "护眼模式开启期间暂停使用日计划。" : "Eye care temporarily overrides the day plan." }
    static var planDrag: String {
        isZh ? "拖动中间移动整块，拖动左右边缘调整时长。点选斜纹空档可增加工作或休息。" :
            "Drag the center to move or the edges to resize. Select a striped gap to add work or a break."
    }
    static var planWork: String { isZh ? "工作" : "Work" }
    static var planRest: String { isZh ? "休息" : "Break" }
    static var planFree: String { isZh ? "计划空档" : "Plan gap" }
    static var deleteWork: String { isZh ? "删除工作" : "Delete work" }
    static var deleteRest: String { isZh ? "删除休息" : "Delete break" }
    static var planRestoreDefaults: String { isZh ? "恢复默认" : "Restore Defaults" }
    static var planUndo: String { isZh ? "撤销" : "Undo" }
    static var planRedo: String { isZh ? "重做" : "Redo" }
    static func planRoundNumber(_ n: Int) -> String { isZh ? "第 \(n) 轮" : "Round \(n)" }

    // MARK: - Settings - Section headers
    static var sectionApp: String { isZh ? "应用" : "Application" }
    static var sectionData: String { isZh ? "数据与维护" : "Data & Maintenance" }
    static var sectionRhythm: String { isZh ? "计时节奏" : "Timer Rhythm" }
    static var sectionSchedule: String { isZh ? "工作日程" : "Work Schedule" }
    static var sectionBreakWindow: String { isZh ? "休息窗口" : "Break Window" }
    static var sectionAlertStyle: String { isZh ? "提醒方式" : "Alert Style" }
    static var sectionReminderTexts: String { isZh ? "提醒文案" : "Reminder Messages" }

    // MARK: - Settings - General
    static var workDuration: String { isZh ? "工作时长" : "Work Duration" }
    static var breakDuration: String { isZh ? "休息时长" : "Break Duration" }
    static var dailyGoal: String { isZh ? "每日目标" : "Daily Goal" }
    static var unitMinutes: String { isZh ? "分钟" : "min" }
    static var unitSeconds: String { isZh ? "秒" : "s" }
    static var longBreak: String { isZh ? "长休息" : "Long Break" }
    static var longBreakDesc: String { isZh ? "连续工作多轮后，自动延长休息时间" : "Automatically extend break after consecutive cycles" }
    static var longBreakDescEyeCare: String { isZh ? "护眼期间每 20 分钟远眺 20 秒；每隔几轮，自动把一次远眺换成较长的身体休息" : "During eye care you look away 20s every 20 min; every few cycles, one becomes a longer body break" }
    static var longBreakEvery: String { isZh ? "每" : "Every" }
    static var longBreakCycles: String { isZh ? "轮" : "cycles" }
    static var longBreakDuration: String { isZh ? "长休息时长" : "Long Break Duration" }
    static var eyeCareMode: String { isZh ? "20-20-20 护眼模式" : "20-20-20 Eye Care" }
    static var eyeCareDesc: String { isZh ? "每 20 分钟远眺 20 秒，保护视力" : "Look 20 feet away for 20s every 20 min" }
    static func eyeCareLongBreakHint(everyMinutes: Int, duration: String) -> String {
        isZh ? "≈ 每 \(everyMinutes) 分钟休息 \(duration)" : "≈ Rest \(duration) about every \(everyMinutes) min"
    }

    static func formatBreakDuration(_ seconds: Int) -> String {
        if seconds < 60 {
            return "\(seconds) \(unitSeconds)"
        } else if seconds % 60 == 0 {
            return "\(seconds / 60) \(unitMinutes)"
        } else {
            return "\(seconds / 60)\(unitMinutes)\(seconds % 60)\(unitSeconds)"
        }
    }
    static var unitTimes: String { isZh ? "次" : "times" }
    static var breakWindow: String { isZh ? "休息窗口" : "Break Window" }
    static var preview: String { isZh ? "预览" : "Preview" }
    static var badgeUnlocked: String { isZh ? "恭喜解锁新徽章！" : "Badge Unlocked!" }
    static var breakConfirm: String { isZh ? "休息前确认" : "Confirm Before Break" }
    static var autoPauseOnGoal: String { isZh ? "完成目标后自动停止" : "Auto-stop When Goal Met" }
    static var reminderSound: String { isZh ? "提醒声音" : "Reminder Sound" }
    static var alertSoundRepeatCount: String { isZh ? "连续播放" : "Repeat" }
    static func alertSoundRepeatTimes(_ count: Int) -> String {
        isZh ? "\(count) 次" : "\(count)×"
    }
    static var activityDetectSound: String { isZh ? "操作检测提示音" : "Activity Detection Sound" }
    static var alertSoundLabel: String { isZh ? "提醒声音" : "Alert Sound" }
    static var detectSoundLabel: String { isZh ? "检测提示音" : "Detection Sound" }
    static var shortcutLabel: String { isZh ? "快捷键" : "Shortcut" }
    static var shortcutRecording: String { isZh ? "请按下按键…" : "Press a key…" }
    static var shortcutClickToChange: String { isZh ? "点击修改" : "Click to edit" }
    static func shortcutQuickConfirm(_ key: String) -> String { isZh ? "按下 \(key) 快速确认" : "Press \(key) to confirm" }
    static var shortcutHint: String { isZh ? "开启后，休息提醒弹出或休息结束时，可按快捷键快速确认，无需点击按钮。仅在应用窗口获得焦点时生效。" : "When enabled, press the shortcut to quickly confirm when the break reminder appears or when break ends. Only works when the app window is focused." }
    static var launchAtLogin: String { isZh ? "开机自启动" : "Launch at Login" }
    static var launchAtLoginNeedsApproval: String { isZh ? "等待批准：点击前往「系统设置 → 登录项」允许" : "Pending approval: click to allow in System Settings → Login Items" }
    static var autoCheckUpdate: String { isZh ? "自动检查更新" : "Auto Check for Updates" }
    static var resetOnScreenLock: String { isZh ? "锁屏后重置计时" : "Reset Timer on Screen Lock" }
    static var resetOnScreenLockHint: String { isZh ? "锁屏超过 10 秒后解锁，自动重新开始计时" : "Auto restart timer when unlocking after 10+ seconds" }
    static var language: String { isZh ? "语言" : "Language" }
    static var appearance: String { isZh ? "外观" : "Appearance" }
    static var appearanceSystem: String { isZh ? "跟随系统" : "System" }
    static var appearanceLight: String { isZh ? "浅色" : "Light" }
    static var appearanceDark: String { isZh ? "深色" : "Dark" }
    static var durationChanged: String { isZh ? "时长已变更" : "Duration Changed" }
    static var durationChangedMsg: String { isZh ? "工作或休息时长已修改，是否按新设置重新开始计时？" : "Work or break duration has been changed. Restart the timer with new settings?" }
    static var restartTimer: String { isZh ? "重新计时" : "Restart Timer" }
    static var laterAction: String { isZh ? "稍后再说" : "Later" }
    static var exportData: String { isZh ? "导出数据" : "Export Data" }
    static var exportAction: String { isZh ? "导出" : "Export" }
    static var exportDataDesc: String { isZh ? "导出休息记录、专注记录和设置，不含上班打卡时间" : "Export breaks, focus sessions and settings, excluding clock-in times" }
    static var exportSuccess: String { isZh ? "数据导出成功" : "Data exported successfully" }
    static var exportFailed: String { isZh ? "导出失败" : "Export failed" }
    static var passwordEmpty: String { isZh ? "密码不能为空" : "Password cannot be empty" }
    static var importData: String { isZh ? "导入数据" : "Import Data" }
    static var importAction: String { isZh ? "导入" : "Import" }
    static var importDataDesc: String { isZh ? "从导出的文件恢复记录和设置" : "Restore records and settings from an exported file" }
    static var importConfirmTitle: String { isZh ? "导入数据" : "Import Data" }
    static var importConfirmMsg: String { isZh ? "打卡记录会和现有记录合并，重复的自动跳过。" : "Records are merged with what you already have; duplicates are skipped." }
    static var importPasswordTitle: String { isZh ? "输入密码" : "Enter Password" }
    static var importPasswordMsg: String { isZh ? "这是旧版本导出的加密文件，需要当时设置的密码。" : "This file came from an older version and needs the password set back then." }
    static var importPasswordPlaceholder: String { isZh ? "输入密码" : "Enter password" }
    static var importIncludeConfig: String { isZh ? "同时导入设置（覆盖当前设置）" : "Import settings too (overwrites current)" }
    static var importDone: String { isZh ? "导入完成" : "Import Done" }
    static var importFailed: String { isZh ? "导入失败" : "Import failed" }
    static func importSummary(records: Int, sessions: Int, skipped: Int, rejected: Int) -> String {
        var text = isZh
            ? "新增 \(records) 条打卡、\(sessions) 条工作记录。"
            : "Added \(records) check-ins and \(sessions) work sessions."
        if skipped > 0 {
            text += isZh ? "重复的 \(skipped) 条已跳过。" : " Skipped \(skipped) duplicates."
        }
        if rejected > 0 {
            text += isZh ? "另有 \(rejected) 条日期异常，没有导入。" : " \(rejected) rows had an unusable date and were left out."
        }
        return text
    }
    static var importFileTooLarge: String { isZh ? "文件太大，不像是导出的数据文件。" : "That file is too large to be an exported data file." }
    static var importWrongPassword: String { isZh ? "解不开这个文件，密码可能不对。" : "Couldn't open this file — check the password." }
    static var exportSerializationFailed: String { isZh ? "数据打包失败" : "Couldn't package the data" }
    static func importBackupHint(_ path: String) -> String {
        isZh ? "导入前的数据已备份到 \(path)" : "Data before import was backed up to \(path)"
    }
    static var importMalformed: String { isZh ? "文件内容不完整" : "File content is incomplete" }
    static func importUnsupportedVersion(_ v: Int) -> String {
        isZh ? "这份文件来自更新的版本（v\(v)），升级 HealthTick 后再导入。"
             : "This file was created by a newer version (v\(v)). Update HealthTick to import it."
    }
    static var importBackupFailed: String { isZh ? "备份当前数据失败，已中止导入。" : "Couldn't back up current data. Import canceled." }
    static var importWriteFailed: String { isZh ? "写入失败，已回滚到导入前的状态。" : "Write failed. Rolled back to the state before import." }

    // MARK: - Settings - Reminders
    static var reminderHint: String { isZh ? "休息时随机展示一条提醒" : "A random reminder is shown during breaks" }
    static var addReminderPlaceholder: String { isZh ? "添加新的提醒内容..." : "Add a new reminder..." }
    static var defaultReminder1: String { isZh ? "该起来走走了" : "Time to stand up and walk" }
    static var defaultReminder2: String { isZh ? "该喝水了" : "Time to drink water" }

    // MARK: - Settings - About
    static var checkUpdate: String { isZh ? "检查更新" : "Check for Updates" }
    static var checking: String { isZh ? "检查中..." : "Checking..." }
    static var sponsorSupport: String { isZh ? "捐赠支持" : "Donate" }
    static var resetAllData: String { isZh ? "重置数据" : "Reset Data" }
    static var resetWarning: String { isZh ? "此操作将删除所有打卡记录，不可恢复！" : "This will delete all check-in records. This cannot be undone!" }
    static var cancel: String { isZh ? "取消" : "Cancel" }
    static var confirmDelete: String { isZh ? "确认删除" : "Confirm Delete" }
    static var finalConfirm: String { isZh ? "最后确认：真的要清除全部数据吗？" : "Final confirmation: Really delete all data?" }
    static var thinkAgain: String { isZh ? "我再想想" : "Let me think" }
    static var deleteForever: String { isZh ? "彻底删除" : "Delete Forever" }
    static var dataCleared: String { isZh ? "数据已清除" : "Data Cleared" }
    static var resetSettings: String { isZh ? "重置设置" : "Reset Settings" }
    static var resetSettingsWarning: String { isZh ? "将恢复所有设置到默认值（不影响打卡数据）。" : "This will restore all settings to defaults (check-in data is not affected)." }
    static var resetSettingsConfirm: String { isZh ? "确认重置设置" : "Confirm Reset Settings" }
    static var settingsReset: String { isZh ? "设置已重置" : "Settings Reset" }
    static var resetDataWarning: String { isZh ? "将删除所有打卡记录，不可恢复！设置不受影响。" : "This will delete all check-in records permanently! Settings are not affected." }

    // MARK: - Stats Window
    static var todayDone: String { isZh ? "今日完成" : "Today" }
    static var currentStreak: String { isZh ? "当前连续" : "Current Streak" }
    static var maxStreak: String { isZh ? "最长连续" : "Best Streak" }
    static var weekGoal: String { isZh ? "本周达标" : "This Week" }
    static var monthGoal: String { isZh ? "本月达标" : "This Month" }
    static var last7Days: String { isZh ? "近 7 天" : "Last 7 Days" }
    static func totalTimes(_ n: Int) -> String { isZh ? "共 \(n) 次" : "\(n) total" }
    static var last30Days: String { isZh ? "近 30 天" : "Last 30 Days" }
    static func goalDays(_ n: Int) -> String { isZh ? "\(n) 天达标" : "\(n) days met" }
    static var less: String { isZh ? "少" : "Less" }
    static var more: String { isZh ? "多" : "More" }
    static func dayLabel(_ d: Int) -> String { isZh ? "\(d)日" : "\(d)" }
    static var activeDays: String { isZh ? "活跃天数" : "Active Days" }
    static var bestDay: String { isZh ? "单日最高" : "Best Day" }
    static var avgDaily: String { isZh ? "日均完成" : "Daily Avg" }
    static var usingDays: String { isZh ? "使用天数" : "Days Using" }
    static func timesUnit(_ n: Int) -> String { isZh ? "\(n) 次" : "\(n)" }
    static var tabStats: String { isZh ? "统计" : "Statistics" }
    static var tabBadges: String { isZh ? "徽章墙" : "Badges" }
    static var earnedBadges: String { isZh ? "已获得徽章" : "Badges Earned" }
    static func badgeCount(_ n: Int) -> String { isZh ? "\(n) 枚" : "\(n)" }
    static var noBadgesYet: String { isZh ? "坚持打卡解锁徽章" : "Keep checking in to unlock badges" }
    static func firstBadgeHint(_ days: Int) -> String {
        isZh ? "连续达标 \(days) 天即可获得第一枚" : "Reach \(days) consecutive days for your first badge"
    }
    static var nextGoal: String { isZh ? "下一个目标" : "Next Goal" }
    static func daysToUnlock(_ days: Int) -> String {
        isZh ? "再坚持 \(days) 天解锁新徽章" : "\(days) more days to unlock a new badge"
    }

    // MARK: - Encourage
    static var encourageGoalMet: String { isZh ? "今日已达标，继续保持！" : "Goal met today, keep it up!" }
    static var encourageNoRecord: String { isZh ? "还没有达标记录，今天开始吧！" : "No records yet. Start today!" }
    static var encourageYesterday: String { isZh ? "昨天达标了，今天也加油！" : "You met the goal yesterday, keep going!" }
    static func encourageGapShort(_ days: Int) -> String {
        isZh ? "已经 \(days) 天没达标了，重新开始！" : "It's been \(days) days. Time to restart!"
    }
    static func encourageGapLong(_ days: Int) -> String {
        isZh ? "距上次达标已 \(days) 天，今天是新的开始！" : "\(days) days since last goal. Today is a fresh start!"
    }

    // MARK: - Badges
    static func badgeName(_ days: Int) -> String {
        if isZh {
            switch days {
            case 3: return "迈出第一步"
            case 7: return "初心者"
            case 14: return "习惯养成"
            case 21: return "三周达人"
            case 30: return "健康卫士"
            case 50: return "半百之约"
            case 60: return "钢铁意志"
            case 90: return "季度王者"
            case 100: return "传奇坚持"
            case 180: return "半年之星"
            case 365: return "年度传说"
            default: return ""
            }
        } else {
            switch days {
            case 3: return "First Steps"
            case 7: return "Beginner"
            case 14: return "Habit Formed"
            case 21: return "3-Week Pro"
            case 30: return "Health Guardian"
            case 50: return "Half Century"
            case 60: return "Iron Will"
            case 90: return "Quarter King"
            case 100: return "Legendary"
            case 180: return "Half-Year Star"
            case 365: return "Annual Legend"
            default: return ""
            }
        }
    }

    static func badgeDesc(_ days: Int) -> String {
        if isZh {
            return "连续达标 \(days) 天"
        } else {
            return "\(days) consecutive days"
        }
    }

    // MARK: - Update Checker
    static var newVersionFound: String { isZh ? "发现新版本" : "New Version Available" }
    static func updateVersionInfo(_ remote: String, _ current: String) -> String {
        isZh ? "v\(remote) 已发布（当前 v\(current)）" : "v\(remote) is available (current v\(current))"
    }
    static var updateInstall: String { isZh ? "立即更新" : "Install Update" }
    static var updateSkip: String { isZh ? "跳过此版本" : "Skip This Version" }
    static var updateRemindLater: String { isZh ? "稍后提醒" : "Remind Me Later" }
    static var updateDownloading: String { isZh ? "正在下载更新..." : "Downloading update..." }
    static var updateReady: String { isZh ? "下载完成，准备安装" : "Ready to install" }
    static var updateInstallRestart: String { isZh ? "安装并重启" : "Install & Restart" }
    static var updateCancel: String { isZh ? "取消" : "Cancel" }
    static var noUpdateTitle: String { isZh ? "暂无更新" : "No Update Available" }
    static func noUpdateMsg(_ ver: String) -> String { isZh ? "当前版本 v\(ver) 已是最新。" : "Current version v\(ver) is already up to date." }
    static func networkError(_ msg: String) -> String { isZh ? "网络错误: \(msg)" : "Network error: \(msg)" }
    static func downloadFailed(_ msg: String) -> String { isZh ? "下载失败: \(msg)" : "Download failed: \(msg)" }
    static var updateIncomplete: String { isZh ? "下载不完整或校验失败，请重试" : "Download incomplete or failed verification, please retry" }

    // MARK: - Menu Bar Commands
    static var checkForUpdates: String { isZh ? "检查更新..." : "Check for Updates..." }
    static var helpMenu: String { isZh ? "HealthTick 帮助" : "HealthTick Help" }

    // MARK: - Help View
    static var helpTitle: String { isZh ? "HealthTick 使用指南" : "HealthTick User Guide" }
    static var helpCoreWorkflow: String { isZh ? "核心工作流程" : "Core Workflow" }
    static var helpStep1Title: String { isZh ? "工作计时" : "Work Timer" }
    static var helpStep1Desc: String {
        isZh ? "启动后自动开始工作倒计时（默认 60 分钟），菜单栏图标显示为行走人物。"
            : "Automatically starts a work countdown (default 60 min). The menu bar icon shows a walking figure."
    }
    static var helpStep2Title: String { isZh ? "休息提醒" : "Break Reminder" }
    static var helpStep2Desc: String {
        isZh ? "倒计时结束后弹出提醒，可设置是否需要手动确认。"
            : "A reminder pops up when the countdown ends. You can configure whether manual confirmation is needed."
    }
    static var helpStep3Title: String { isZh ? "强制休息" : "Forced Break" }
    static var helpStep3Desc: String {
        isZh ? "进入休息倒计时（默认 2 分钟），弹出休息窗口。如果检测到你仍在操作，倒计时会暂停，直到你真正离开。"
            : "Enters a break countdown (default 2 min) with a break window. If activity is detected, the countdown pauses until you actually leave."
    }
    static var helpStep4Title: String { isZh ? "继续工作" : "Resume Work" }
    static var helpStep4Desc: String {
        isZh ? "休息结束后确认回来，自动开始下一轮工作计时。"
            : "After confirming you're back from break, the next work timer starts automatically."
    }
    static var helpFeatures: String { isZh ? "功能说明" : "Features" }
    static var helpFeatureWorkDuration: String { isZh ? "每轮工作时长，最短 1 分钟。" : "Work duration per round, starting at 1 minute." }
    static var helpFeatureBreakDuration: String { isZh ? "每次休息时长，最短 20 秒。" : "Break duration, starting at 20 seconds." }
    static var helpFeatureDailyGoal: String { isZh ? "每天需要完成的休息次数，范围 1-20 次。达标后连续天数 +1。" : "Daily required break count, range 1-20. Meeting the goal adds to your streak." }
    static var helpFeatureBreakPos: String { isZh ? "可选右上角、左上角、屏幕中央（悬浮）或全屏强制。" : "Options: top-right, top-left, center (floating), or fullscreen (forced)." }
    static var helpFeatureBreakPosTitle: String { isZh ? "休息窗口位置" : "Break Window Position" }
    static var helpFeatureBreakConfirm: String { isZh ? "开启后，工作结束需手动确认才进入休息；关闭则自动进入休息倒计时。" : "When enabled, you must confirm before entering break. When disabled, break starts automatically." }
    static var helpFeatureBreakConfirmTitle: String { isZh ? "休息确认" : "Break Confirmation" }
    static var helpFeatureSound: String {
        isZh ? "工作结束时播放提示音，可设置连续播放次数。" : "Plays a sound when work time ends; set how many times it repeats."
    }
    static var helpFeatureSoundTitle: String { isZh ? "提醒声音" : "Reminder Sound" }
    static var helpFeatureDetectSound: String { isZh ? "休息期间检测到操作时播放提示音，提醒你停下来。" : "Plays a sound when activity is detected during break, reminding you to stop." }
    static var helpFeatureDetectSoundTitle: String { isZh ? "操作检测提示音" : "Activity Detection Sound" }
    static var helpFeatureReset: String { isZh ? "重新开始当前工作计时。" : "Restart the current work timer." }
    static var helpFeatureResetTitle: String { isZh ? "重置" : "Reset" }
    static var helpFeaturePause: String { isZh ? "暂停当前倒计时，恢复后从暂停处继续。" : "Pause the current countdown and resume from where you left off." }
    static var helpFeaturePauseTitle: String { isZh ? "暂停 / 继续" : "Pause / Resume" }
    static var helpFeatureResetData: String { isZh ? "在设置 > 关于中可清除所有打卡记录（需三次确认）。" : "Clear all check-in records in Settings > About (requires triple confirmation)." }
    static var helpFeatureResetDataTitle: String { isZh ? "重置数据" : "Reset Data" }
    static var helpBreakWindow: String { isZh ? "休息窗口" : "Break Window" }
    static var helpBreakWindowDesc: String { isZh ? "休息期间会弹出一个提示窗口，显示倒计时和随机提醒语。" : "A window pops up during breaks showing the countdown and a random reminder." }
    static var helpBreakWindowDetect: String {
        isZh ? "**操作检测**：如果你在休息期间继续使用电脑（空闲时间 < 3 秒），倒计时会自动暂停，确保你真正休息了足够时间。"
            : "**Activity Detection**: If you continue using the computer during break (idle < 3 sec), the countdown pauses to ensure you truly rest."
    }
    static var helpBreakWindowSkip2: String {
        isZh ? "**跳过本次**：提醒弹出时点「这次先不休息」即可直接回到工作，该次会计入跳过次数。"
            : "**Skip This Break**: Tap \"Skip this break\" on the reminder to go straight back to work — it still counts toward your skip tally."
    }
    static var helpBreakWindowSkip: String {
        isZh ? "**强制跳过**：连续快速点击休息窗口 3 次可以强制关闭（紧急情况使用）。"
            : "**Force Skip**: Click the skip button 3 times quickly to force-close the break window (for emergencies)."
    }
    static var helpBadgeSystem: String { isZh ? "徽章激励体系" : "Badge System" }
    static var helpBadgeSystemDesc: String {
        isZh ? "通过连续达标或累计打卡解锁徽章。徽章只有获得后才会显示，保持神秘感！以下是完整的徽章列表："
            : "Unlock badges by consecutive streaks or cumulative check-ins. Badges are hidden until earned! Here's the complete list:"
    }
    static var helpBadgeStreak: String { isZh ? "连续打卡徽章" : "Streak Badges" }
    static var helpBadgeTotal: String { isZh ? "累计打卡徽章" : "Cumulative Badges" }
    static var helpTips: String { isZh ? "使用建议" : "Tips" }
    static var helpTip1: String { isZh ? "推荐工作 45-60 分钟，休息 2-5 分钟，符合番茄工作法理念。" : "Work 45-60 min, rest 2-5 min — aligns with the Pomodoro technique." }
    static var helpTip2: String { isZh ? "每日目标建议设为 6-8 次，对应 6-8 小时工作时间。" : "Set daily goal to 6-8 times, matching 6-8 hours of work." }
    static var helpTip3: String { isZh ? "休息时离开座位走动、远眺窗外、做简单拉伸效果最佳。" : "During breaks, walk around, look out the window, or do simple stretches." }
    static var helpTip4: String { isZh ? "连续达标的关键是坚持——即使忙碌的日子也尝试完成最低目标。" : "Consistency is key — try to meet the goal even on busy days." }
    static var helpTip5: String { isZh ? "使用全屏强制模式可以最大程度确保你去休息。" : "Use fullscreen forced mode to maximize your chance of actually resting." }
    static var helpUpdateSection: String { isZh ? "检查更新" : "Check for Updates" }
    static var helpUpdateDesc: String {
        isZh ? "HealthTick 支持通过 GitHub Releases 自动检查更新。在设置 > 关于页面可以手动检查，也会在启动时自动检查。发现新版本后会提示下载。"
            : "HealthTick checks for updates via GitHub Releases. You can manually check in Settings > About, or it checks automatically on launch."
    }
    static var helpSponsorSection: String { isZh ? "赞助支持" : "Sponsor" }
    static var helpSponsorDesc: String {
        isZh ? "HealthTick 完全免费。如果它对你的健康有帮助，欢迎赞助支持开发者继续维护和改进！"
            : "HealthTick is completely free. If it helps your health, consider sponsoring the developer!"
    }
    static var helpSponsorThanks: String { isZh ? "感谢每一位支持者" : "Thanks to every supporter" }
    static var wechatPay: String { isZh ? "微信支付" : "WeChat Pay" }
    static var alipay: String { isZh ? "支付宝" : "Alipay" }
    static var githubPage: String { "GitHub" }

    // MARK: - Window Titles
    static var settingsWindow: String { isZh ? "设置" : "Settings" }
    static var helpWindow: String { isZh ? "帮助" : "Help" }
    static var statsWindow: String { isZh ? "成就" : "Achievements" }
    static var onboardingWindow: String { isZh ? "欢迎" : "Welcome" }

    // MARK: - Quiet Hours
    static var quietHours: String { isZh ? "休息时段" : "Quiet Hours" }
    static var quietHoursActive: String { isZh ? "休息时段中" : "Quiet Hours" }
    static var addQuietHour: String { isZh ? "添加休息时段" : "Add Quiet Period" }
    static var quietHoursHelp: String { isZh ? "在休息时段内，计时器会自动暂停，不会弹出休息提醒。适合设置午休、会议等不需要提醒的时间段。可指定星期几生效，不选则每天生效。" : "During quiet hours, the timer pauses automatically and no break reminders will appear. Use this for lunch breaks, meetings, or other times you don't need reminders. You can specify which days of the week it applies to." }
    static var quietWeekdaysAll: String { isZh ? "每天" : "Every day" }
    static var quietSpecifyDays: String { isZh ? "指定日期" : "Specify days" }
    static var workDays: String { isZh ? "工作日" : "Work Days" }
    static var holidaySync: String { isZh ? "同步国家节假日" : "Sync National Holidays" }
    static var holidaySyncDesc: String {
        isZh
            ? "开启后按国务院公布的放假与调休安排判断工作日；未在节假日表中的日期仍按下方星期设置。需联网同步数据。"
            : "When enabled, work days follow China's official holiday and make-up workday schedule. Dates not in the synced calendar still use the weekday selection below. Requires network to sync."
    }
    static var holidaySyncNow: String { isZh ? "立即同步" : "Sync Now" }
    static var holidaySyncing: String { isZh ? "同步中…" : "Syncing…" }
    static var holidaySyncLast: String { isZh ? "上次同步" : "Last synced" }
    static var holidaySyncNever: String { isZh ? "尚未同步" : "Not synced yet" }
    static var holidaySyncSuccess: String { isZh ? "同步成功" : "Synced" }
    static var holidaySyncErrorNetwork: String { isZh ? "网络错误，请检查连接后重试" : "Network error. Check your connection and try again." }
    static var holidaySyncErrorAPI: String { isZh ? "节假日数据获取失败，请稍后重试" : "Could not fetch holiday data. Please try again later." }
    static var holidaySyncErrorInvalid: String { isZh ? "无效的请求地址" : "Invalid request URL" }
    static var holidayWeekdayFallback: String { isZh ? "默认工作日（节假日表未覆盖的日期）" : "Default workdays (dates not in holiday calendar)" }
    static var holidayViewCalendar: String { isZh ? "查看节假日日历" : "View Holiday Calendar" }
    static var holidayCalendarTitle: String { isZh ? "国家节假日安排" : "National Holiday Calendar" }
    static var holidayCalendarEmpty: String { isZh ? "请先同步节假日数据" : "Sync holiday data first" }
    static var holidayKindRest: String { isZh ? "放假" : "Holiday off" }
    static var holidayKindMakeup: String { isZh ? "调休上班" : "Make-up workday" }
    static var holidayKindDefaultWork: String { isZh ? "工作日" : "Workday" }
    static var holidayKindDefaultOff: String { isZh ? "休息日" : "Day off" }
    static var holidayCountsAsWork: String { isZh ? "计入工作日" : "Counts as workday" }
    static var holidayCountsAsOff: String { isZh ? "不计入工作日" : "Not a workday" }
    static var holidayInOfficialSchedule: String { isZh ? "国务院安排" : "Official schedule" }
    static var holidayByWeekday: String { isZh ? "按星期设置" : "By weekday setting" }
    static func holidayMonthTitle(year: Int, month: Int) -> String {
        if isZh { return "\(year)年\(month)月" }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US")
        let comps = DateComponents(year: year, month: month, day: 1)
        let cal = Calendar(identifier: .gregorian)
        guard let date = cal.date(from: comps) else { return "\(month)/\(year)" }
        fmt.dateFormat = "MMMM yyyy"
        return fmt.string(from: date)
    }
    static var monday: String { isZh ? "一" : "Mon" }
    static var tuesday: String { isZh ? "二" : "Tue" }
    static var wednesday: String { isZh ? "三" : "Wed" }
    static var thursday: String { isZh ? "四" : "Thu" }
    static var friday: String { isZh ? "五" : "Fri" }
    static var saturday: String { isZh ? "六" : "Sat" }
    static var sunday: String { isZh ? "日" : "Sun" }

    static func weekdayName(_ weekday: Int) -> String {
        switch weekday {
        case 1: return sunday
        case 2: return monday
        case 3: return tuesday
        case 4: return wednesday
        case 5: return thursday
        case 6: return friday
        case 7: return saturday
        default: return ""
        }
    }

    // MARK: - Onboarding
    static var onboardingWelcome: String { isZh ? "欢迎使用 HealthTick" : "Welcome to HealthTick" }
    static var onboardingWelcomeDesc: String { isZh ? "让我们花一分钟来设置你的工作节奏" : "Let's take a minute to set up your work rhythm" }
    static var onboardingWorkSchedule: String { isZh ? "工作时间" : "Work Schedule" }
    static var onboardingWorkStart: String { isZh ? "上班时间" : "Start Time" }
    static var onboardingWorkEnd: String { isZh ? "下班时间" : "End Time" }
    static var onboardingLunchBreak: String { isZh ? "午休时间" : "Lunch Break" }
    static var onboardingLunchStart: String { isZh ? "午休开始" : "Lunch Start" }
    static var onboardingLunchEnd: String { isZh ? "午休结束" : "Lunch End" }
    static var onboardingWorkDays: String { isZh ? "工作日" : "Work Days" }
    static var onboardingWorkRhythm: String { isZh ? "工作节奏" : "Work Rhythm" }
    static var onboardingWorkInterval: String { isZh ? "每次工作多久休息" : "Work before break" }
    static var onboardingBreakDuration: String { isZh ? "每次休息多久" : "Break duration" }
    static var onboardingSummary: String { isZh ? "推荐设置" : "Recommended Settings" }
    static var onboardingEffectiveWork: String { isZh ? "有效工作时间" : "Effective Work Time" }
    static var onboardingDailyGoal: String { isZh ? "每日目标" : "Daily Goal" }
    static var onboardingNext: String { isZh ? "下一步" : "Next" }
    static var onboardingBack: String { isZh ? "上一步" : "Back" }
    static var onboardingFinish: String { isZh ? "开始使用" : "Get Started" }
    static var onboardingSkip: String { isZh ? "跳过" : "Skip" }
    static func onboardingGoalRecommendation(_ n: Int) -> String {
        isZh ? "推荐每日 \(n) 次" : "Recommended: \(n) times/day"
    }
    static var reopenOnboarding: String { isZh ? "设置引导" : "Setup Guide" }
    static var onboardingOpen: String { isZh ? "打开" : "Open" }
    static var onboardingSettingsHint: String { isZh ? "以上设置随时可在「设置 → 应用」中修改" : "You can change these anytime in Settings → App" }

    // MARK: - Total Badges
    static var streakBadges: String { isZh ? "连续徽章" : "Streak Badges" }
    static var totalBadges: String { isZh ? "累计徽章" : "Total Badges" }

    static func totalBadgeName(_ count: Int) -> String {
        if isZh {
            switch count {
            case 10: return "初始积累"
            case 20: return "渐入佳境"
            case 50: return "半百积累"
            case 100: return "百次里程"
            case 200: return "双百突破"
            case 500: return "五百征途"
            case 1000: return "千次大师"
            case 2000: return "两千巅峰"
            case 5000: return "五千传奇"
            default: return ""
            }
        } else {
            switch count {
            case 10: return "First Ten"
            case 20: return "Getting Started"
            case 50: return "Fifty Mark"
            case 100: return "Century"
            case 200: return "Double Century"
            case 500: return "Five Hundred"
            case 1000: return "Thousand Master"
            case 2000: return "Two Thousand Peak"
            case 5000: return "Five Thousand Legend"
            default: return ""
            }
        }
    }

    static func totalBadgeDesc(_ count: Int) -> String {
        isZh ? "累计打卡 \(count) 次" : "\(count) total check-ins"
    }

    // MARK: - Work Hours
    static var workHoursLabel: String { isZh ? "工作时间" : "Work Hours" }
    static var workHoursHelp: String { isZh ? "开启后，仅在设定的工作时间内运行计时器。下班后自动暂停，可点击「继续工作」进入加班模式。" : "When enabled, the timer only runs during set work hours. It auto-pauses after hours. Tap \"Continue Working\" for overtime." }
    static var workStartTime: String { isZh ? "开始" : "Start" }
    static var workEndTime: String { isZh ? "结束" : "End" }
    static var continueWorking: String { isZh ? "点击继续工作" : "Tap to Continue" }
    static var outsideWorkHours: String { isZh ? "非工作时间" : "Outside Work Hours" }
    static var dailyGoalReached: String { isZh ? "今日目标已完成！" : "Daily goal reached!" }

    // MARK: - Off-Work Summary
    static var offWorkSummaryLabel: String { isZh ? "下班提醒" : "Off-Work Reminder" }
    static var offWorkSummaryHelp: String {
        isZh ? "每天首次检测到键盘或鼠标操作时，自动打卡。工作日从打卡起计时，满设定时长后提醒下班，午休也计入时长。仅在本机保存打卡时间，不记录输入内容。"
            : "Your first keyboard or mouse activity each day clocks you in. On workdays, the reminder follows the duration you set, including breaks. Only the time is saved locally. No input content is recorded."
    }
    static var unitHours: String { isZh ? "小时" : "hr" }
    static var enableOffWork: String { isZh ? "开启提醒" : "Enable Reminder" }
    static var saveWorkDuration: String { isZh ? "保存" : "Save" }
    static var waitingForWorkInput: String { isZh ? "等待首次键盘或鼠标操作" : "Waiting for keyboard or mouse activity" }
    static func workCheckInStatus(_ start: String, _ end: String, nextDay: Bool, workDay: Bool) -> String {
        if isZh {
            let reminder = workDay ? "预计下班 \(nextDay ? "次日 " : "")\(end)" : "非工作日，不提醒"
            return "今日打卡 \(start) · \(reminder)"
        }
        let reminder = workDay ? "Off work \(nextDay ? "tomorrow " : "")\(end)" : "Day off, no reminder"
        return "Clocked in \(start) · \(reminder)"
    }
    static var offWorkSummaryTitle: String { isZh ? "到下班时间了" : "Time to Wrap Up" }
    static func offWorkSummaryStats(_ minutes: Int, _ breaks: Int, isToday: Bool) -> String {
        isZh ? "\(isToday ? "今天" : "昨天")专注工作 \(formatWorkTime(minutes))，完成 \(breaks) 次休息" : "Focused for \(formatWorkTime(minutes)) \(isToday ? "today" : "yesterday") · \(breaks) breaks"
    }
    static var offWorkSummaryFooter: String { isZh ? "辛苦了，注意休息 🌇" : "Great work — time to rest 🌇" }
    static var offWorkSummaryDismiss: String { isZh ? "知道了" : "Got it" }

    // MARK: - Skip Detection
    static var skipWarningMenu: String { isZh ? "今日多次跳过休息，注意健康" : "Breaks skipped today, take care" }
    static func skipWarningBreak(_ count: Int) -> String {
        isZh ? "今天已跳过 \(count) 次休息，身体需要你的关注" : "You've skipped \(count) breaks today. Your body needs attention"
    }
    static var todaySkipped: String { isZh ? "跳过" : "Skip" }

    // MARK: - Break Activities
    static var breakActivity: String { isZh ? "休息建议" : "Break Suggestion" }

    // MARK: - Work Time
    static var workTimeLabel: String { isZh ? "工时" : "Work" }
    static var todayWorkTimeLabel: String { isZh ? "今日工时" : "Today Work" }
    static var todayWorkedPrefix: String { isZh ? "今日已工作" : "Worked today" }
    static var checkInCountLabel: String { isZh ? "打卡次数" : "Check-ins" }
    static var workDurationLabel: String { isZh ? "工作时长" : "Work Time" }

    static func formatWorkTime(_ minutes: Int) -> String {
        if minutes < 60 {
            return isZh ? "\(minutes)分钟" : "\(minutes)m"
        }
        let h = minutes / 60
        let m = minutes % 60
        if m > 0 {
            return isZh ? "\(h)小时\(m)分" : "\(h)h \(m)m"
        }
        return isZh ? "\(h)小时" : "\(h)h"
    }

    static func formatWorkTimeShort(_ minutes: Int) -> String {
        if minutes < 60 {
            return isZh ? "\(minutes)分" : "\(minutes)m"
        }
        let h = minutes / 60
        let m = minutes % 60
        if m > 0 {
            return isZh ? "\(h)时\(m)分" : "\(h)h\(m)m"
        }
        return isZh ? "\(h)时" : "\(h)h"
    }

    // MARK: - Share
    static var share: String { isZh ? "分享" : "Share" }
    static var shareCopied: String { isZh ? "已复制到剪贴板" : "Copied to clipboard" }
    static var shareGoalReached: String { isZh ? "🎉 今日目标已达成！" : "🎉 Daily Goal Achieved!" }
    static var shareKeepGoing: String { isZh ? "💪 继续加油中..." : "💪 Keep going..." }
    static var shareStreak: String { isZh ? "连续" : "Streak" }
    static var shareMaxStreak: String { isZh ? "最长" : "Best" }
    static var shareTotalBreaks: String { isZh ? "累计" : "Total" }
    static var shareWorkTime: String { isZh ? "工时" : "Work" }
    static var shareCopyAction: String { isZh ? "复制" : "Copy" }
    static var shareSaveAction: String { isZh ? "保存" : "Save" }
    static var shareMore: String { isZh ? "分享" : "Share" }
    static var shareSaved: String { isZh ? "已保存" : "Saved" }
    static var sharePreviewSubtitle: String { isZh ? "今日成就卡片" : "Daily Achievement Card" }
}
