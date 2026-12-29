import AppKit

/// A one-shot listener. Only event timestamps cross into the app state.
@MainActor
final class WorkInput {
    private var local: Any?
    private var global: Any?
    private var timer: Timer?
    private var beforeSleep: [CGEventType: UInt32] = [:]
    private var pending: Date?
    var isListening: Bool { timer != nil }

    nonisolated private static let types: [CGEventType] = [
        .keyDown, .flagsChanged, .mouseMoved, .leftMouseDown, .rightMouseDown,
        .otherMouseDown, .scrollWheel, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged
    ]

    /// During sleep, idle time and wall time can diverge. Exclude events that
    /// haven't changed since sleep, including when midnight passed asleep.
    func prepareForSleep() {
        beforeSleep = Dictionary(uniqueKeysWithValues: Self.types.map {
            ($0, CGEventSource.counterForEventType(.combinedSessionState, eventType: $0))
        })
    }

    func start(since start: Date, record: @escaping (Date) -> Bool) {
        guard !isListening else { return }
        let observe: (NSEvent?) -> Void = { [weak self] event in
            guard let self, self.isListening else { return }
            // Once captured, leave any write retries to the timer, not every mouse move.
            if self.pending != nil && event != nil { return }
            if self.pending == nil {
                let now = Date()
                let age = event.map { ProcessInfo.processInfo.systemUptime - $0.timestamp }
                self.pending = Self.firstActivity(since: start, now: now, eventAge: age) { type in
                    if let count = self.beforeSleep[type],
                       count == CGEventSource.counterForEventType(.combinedSessionState, eventType: type) {
                        return .infinity
                    }
                    return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: type)
                }
            }
            if let first = self.pending, record(first) { self.stop() }
        }

        let mouse: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDown, .rightMouseDown, .otherMouseDown,
                                           .scrollWheel, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
        let all = mouse.union([.keyDown, .flagsChanged])
        local = NSEvent.addLocalMonitorForEvents(matching: all) { event in
            observe(event)
            return event
        }
        // Ask for no new permissions. When global key events aren't available,
        // the Core Graphics idle times still cover typing in other applications.
        global = NSEvent.addGlobalMonitorForEvents(matching: CGPreflightListenEventAccess() ? all : mouse) {
            observe($0)
        }
        let timer = Timer(timeInterval: 0.5, repeats: true) { _ in
            MainActor.assumeIsolated { observe(nil) }
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func stop() {
        if let local { NSEvent.removeMonitor(local) }
        if let global { NSEvent.removeMonitor(global) }
        local = nil
        global = nil
        timer?.invalidate()
        timer = nil
        pending = nil
    }

    nonisolated static func firstActivity(since start: Date, now: Date, eventAge: TimeInterval? = nil,
                                          idleSeconds: (CGEventType) -> TimeInterval) -> Date? {
        let elapsed = now.timeIntervalSince(start)
        // Keep the earliest eligible event even during a burst of mouse moves.
        // An unavailable Window Server may report all idle times as zero.
        var age = types.map(idleSeconds).filter { $0 > 0 && $0 <= elapsed }.max()
        if let eventAge, eventAge >= 0, eventAge <= elapsed { age = max(age ?? 0, eventAge) }
        return age.map { now.addingTimeInterval(-$0) }
    }
}
