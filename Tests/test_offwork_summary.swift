#!/usr/bin/env swift
import Foundation

// Keep the original standalone entry point, but exercise the production
// scheduler and SQLite store instead of maintaining a copy of the trigger.
let tests = Process()
tests.executableURL = URL(fileURLWithPath: "/usr/bin/env")
tests.currentDirectoryURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
tests.arguments = ["swift", "test", "--filter", "OffWorkScheduleTests"]
try tests.run()
tests.waitUntilExit()
exit(tests.terminationStatus)
