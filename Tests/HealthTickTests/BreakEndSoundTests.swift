import XCTest
@testable import HealthTick

final class BreakEndSoundTests: XCTestCase {
    func testDisabledByDefault() {
        XCTAssertNil(AppConfig().breakEndSoundToPlay)
        XCTAssertNil(Database(path: ":memory:").loadConfig().breakEndSoundToPlay)
    }

    func testIndependentOfReminderAndActivitySounds() {
        var config = AppConfig()
        config.soundEnabled = false
        config.breakDetectSound = false
        config.breakEndSound = true
        XCTAssertEqual(config.breakEndSoundToPlay, "Ping")
        config.breakEndSound = false
        config.soundEnabled = true
        config.breakDetectSound = true
        XCTAssertNil(config.breakEndSoundToPlay)
    }

    func testSettingsSurviveSaveAndImport() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let db = Database(path: dir.appendingPathComponent("data.db").path)
        var config = db.loadConfig()
        config.breakEndSoundName = "Hero"
        config.breakEndSound = true
        db.saveConfig(config)
        XCTAssertEqual(db.loadConfig().breakEndSoundToPlay, "Hero")
        let data = db.exportAllData()
        config.breakEndSound = false
        db.saveConfig(config)
        XCTAssertNil(db.loadConfig().breakEndSoundToPlay)
        XCTAssertEqual(db.loadConfig().breakEndSoundName, "Hero")
        _ = try db.importData(data, includeConfig: true)
        XCTAssertEqual(db.loadConfig().breakEndSoundToPlay, "Hero")
    }
}
