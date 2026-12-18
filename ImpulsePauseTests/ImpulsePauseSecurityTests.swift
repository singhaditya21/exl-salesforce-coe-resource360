import Foundation
import SwiftData
import XCTest
@testable import ImpulsePause

final class ImpulsePauseSecurityTests: XCTestCase {

    func testSafeURLValidatorBlocksMaliciousSchemesAndAllowsHTTPS() {
        XCTAssertNil(SafeURLValidator.validatedWebURL(from: nil))
        XCTAssertNil(SafeURLValidator.validatedWebURL(from: ""))
        XCTAssertNil(SafeURLValidator.validatedWebURL(from: "javascript:alert(1)"))
        XCTAssertNil(SafeURLValidator.validatedWebURL(from: "file:///etc/passwd"))
        XCTAssertNil(SafeURLValidator.validatedWebURL(from: "tel://+18005551234"))
        XCTAssertNil(SafeURLValidator.validatedWebURL(from: "sms://+18005551234"))
        XCTAssertNil(SafeURLValidator.validatedWebURL(from: "impulsepause://new"))

        let oversized = "https://example.com/" + String(repeating: "a", count: 3_000)
        XCTAssertNil(SafeURLValidator.validatedWebURL(from: oversized))

        let validHTTPS = SafeURLValidator.validatedWebURL(from: "  https://www.apple.com/iphone/  ")
        XCTAssertEqual(validHTTPS?.absoluteString, "https://www.apple.com/iphone/")
    }

    func testBackupRestoreRejectsOversizedPayloadAndSanitizesMaliciousFields() throws {
        // 1. Oversized payload (> 10 MB) must fail closed before JSON deserialization
        let hugeData = Data(repeating: 0x20, count: ImpulseBackupDocument.maxBackupBytes + 1)
        XCTAssertThrowsError(try ImpulseBackupDocument.decode(from: hugeData)) { error in
            XCTAssertEqual(error as? BackupRestoreError, .payloadTooLarge(maxBytes: ImpulseBackupDocument.maxBackupBytes))
        }

        // 2. Malicious/corrupted field bounds are clamped and unsafe URL schemes stripped
        let maliciousRecord = ImpulseItemExportRecord(
            id: UUID(),
            title: String(repeating: "X", count: 1_500),
            priceCents: -999_999,
            category: "unknown_injected_category",
            trigger: "unknown_injected_trigger",
            createdAt: .now,
            targetUnlockAt: .now,
            initialDurationHours: -500,
            snoozeCount: -99,
            status: "invalid_status",
            resolvedAt: nil,
            notes: String(repeating: "N", count: 9_000),
            sourceURLString: "javascript:window.location='http://evil.invalid'",
            purchaseReflection: "invalid_reflection",
            reflectionRecordedAt: nil
        )

        let sanitized = ImpulseBackupDocument.sanitizeRecord(maliciousRecord)
        XCTAssertEqual(sanitized.title.count, 200)
        XCTAssertEqual(sanitized.priceCents, 0)
        XCTAssertEqual(sanitized.initialDurationHours, 1)
        XCTAssertEqual(sanitized.snoozeCount, 0)
        XCTAssertEqual(sanitized.notes.count, 2_000)
        XCTAssertNil(sanitized.sourceURLString)

        let item = ImpulseItem(exportRecord: sanitized)
        XCTAssertEqual(item.category, .other)
        XCTAssertEqual(item.trigger, .saleFomo)
        XCTAssertEqual(item.status, .cooling)
        XCTAssertNil(item.purchaseReflection)
    }

    func testFinancialMathResistsNaNInfinityZeroAndNegativeInputs() {
        var prefs = PausePreferences.standard
        prefs.hourlyRate = .nan
        XCTAssertEqual(prefs.workHours(for: 100), 100.0, accuracy: 0.001)

        prefs.hourlyRate = .infinity
        XCTAssertEqual(prefs.workHours(for: 100), 100.0, accuracy: 0.001)

        prefs.hourlyRate = -25
        XCTAssertEqual(prefs.workHours(for: 100), 100.0, accuracy: 0.001)

        prefs.annualReturnRatePercent = .nan
        XCTAssertEqual(prefs.compoundedFutureValue(for: 250), 250)

        prefs.annualReturnRatePercent = 10_000 // Clamped to max 50%/yr safety ceiling
        prefs.compoundingYears = 500          // Clamped to max 50 yrs
        let extreme = prefs.compoundedFutureValue(for: 10)
        XCTAssertTrue(NSDecimalNumber(decimal: extreme).doubleValue.isFinite)
    }
}
