import CoreTransferable
import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

enum BackupRestoreError: LocalizedError, Equatable {
    case payloadTooLarge(maxBytes: Int)
    case tooManyItems(maxItems: Int)

    var errorDescription: String? {
        switch self {
        case let .payloadTooLarge(maxBytes):
            return "Backup file exceeds the \(maxBytes / 1_000_000) MB safety limit."
        case let .tooManyItems(maxItems):
            return "Backup file exceeds the \(maxItems)-item safety limit."
        }
    }
}

struct ImpulseItemExportRecord: Codable, Equatable, Sendable {
    let id: UUID
    let title: String
    let priceCents: Int64
    let category: String
    let trigger: String
    let createdAt: Date
    let targetUnlockAt: Date
    let initialDurationHours: Int
    let snoozeCount: Int
    let status: String
    let resolvedAt: Date?
    let notes: String
    let sourceURLString: String?
    let purchaseReflection: String?
    let reflectionRecordedAt: Date?

    init(
        id: UUID,
        title: String,
        priceCents: Int64,
        category: String,
        trigger: String,
        createdAt: Date,
        targetUnlockAt: Date,
        initialDurationHours: Int,
        snoozeCount: Int,
        status: String,
        resolvedAt: Date?,
        notes: String,
        sourceURLString: String?,
        purchaseReflection: String?,
        reflectionRecordedAt: Date?
    ) {
        self.id = id
        self.title = title
        self.priceCents = priceCents
        self.category = category
        self.trigger = trigger
        self.createdAt = createdAt
        self.targetUnlockAt = targetUnlockAt
        self.initialDurationHours = initialDurationHours
        self.snoozeCount = snoozeCount
        self.status = status
        self.resolvedAt = resolvedAt
        self.notes = notes
        self.sourceURLString = sourceURLString
        self.purchaseReflection = purchaseReflection
        self.reflectionRecordedAt = reflectionRecordedAt
    }

    init(item: ImpulseItem) {
        self.id = item.id
        self.title = item.title
        self.priceCents = item.priceCents
        self.category = item.categoryRaw
        self.trigger = item.triggerRaw
        self.createdAt = item.createdAt
        self.targetUnlockAt = item.targetUnlockAt
        self.initialDurationHours = item.initialDurationHours
        self.snoozeCount = item.snoozeCount
        self.status = item.statusRaw
        self.resolvedAt = item.resolvedAt
        self.notes = item.notes
        self.sourceURLString = item.sourceURLString
        self.purchaseReflection = item.purchaseReflectionRaw
        self.reflectionRecordedAt = item.reflectionRecordedAt
    }
}

struct BackupImportResult: Equatable, Sendable {
    let insertedCount: Int
    let updatedCount: Int
    let restoredPreferences: Bool
}

struct ImpulseBackupDocument: Codable, Equatable, Sendable, Transferable {
    let schemaVersion: Int
    let exportedAt: Date
    let preferences: PausePreferences
    let items: [ImpulseItemExportRecord]

    init(items: [ImpulseItem], preferences: PausePreferences, exportedAt: Date = .now) {
        self.schemaVersion = 2
        self.exportedAt = exportedAt
        self.preferences = preferences
        self.items = items.map(ImpulseItemExportRecord.init(item:))
    }

    func encodeJSONData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    static let maxBackupBytes = 10_000_000
    static let maxBackupItems = 5_000

    static func decode(from data: Data) throws -> ImpulseBackupDocument {
        guard data.count <= maxBackupBytes else {
            throw BackupRestoreError.payloadTooLarge(maxBytes: maxBackupBytes)
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(ImpulseBackupDocument.self, from: data)
        guard decoded.items.count <= maxBackupItems else {
            throw BackupRestoreError.tooManyItems(maxItems: maxBackupItems)
        }
        return decoded
    }

    static func sanitizeRecord(_ record: ImpulseItemExportRecord) -> ImpulseItemExportRecord {
        let trimmedTitle = record.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeTitle = trimmedTitle.isEmpty ? "Imported Item" : String(trimmedTitle.prefix(200))
        let safeCents = min(Int64(100_000_000_00), max(Int64(0), record.priceCents))
        let safeHours = min(8_760, max(1, record.initialDurationHours))
        let safeSnoozes = min(1_000, max(0, record.snoozeCount))
        let safeNotes = String(record.notes.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2_000))
        let safeURL = SafeURLValidator.sanitizedWebURLString(from: record.sourceURLString)

        return ImpulseItemExportRecord(
            id: record.id,
            title: safeTitle,
            priceCents: safeCents,
            category: record.category,
            trigger: record.trigger,
            createdAt: record.createdAt,
            targetUnlockAt: record.targetUnlockAt,
            initialDurationHours: safeHours,
            snoozeCount: safeSnoozes,
            status: record.status,
            resolvedAt: record.resolvedAt,
            notes: safeNotes,
            sourceURLString: safeURL,
            purchaseReflection: record.purchaseReflection,
            reflectionRecordedAt: record.reflectionRecordedAt
        )
    }

    @MainActor
    static func restore(
        from data: Data,
        into context: ModelContext,
        restorePreferences: Bool = true,
        defaults: UserDefaults = .standard
    ) throws -> BackupImportResult {
        let document = try decode(from: data)
        let existingItems = try context.fetch(FetchDescriptor<ImpulseItem>())
        var existingByID: [UUID: ImpulseItem] = [:]
        for item in existingItems {
            existingByID[item.id] = item
        }

        var inserted = 0
        var updated = 0

        for rawRecord in document.items {
            let record = sanitizeRecord(rawRecord)
            if let match = existingByID[record.id] {
                match.apply(exportRecord: record)
                updated += 1
            } else {
                let created = ImpulseItem(exportRecord: record)
                context.insert(created)
                inserted += 1
            }
        }

        try context.save()

        if restorePreferences {
            document.preferences.save(to: defaults)
        }

        return BackupImportResult(
            insertedCount: inserted,
            updatedCount: updated,
            restoredPreferences: restorePreferences
        )
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { document in
            try document.encodeJSONData()
        }
        .suggestedFileName("impulse-pause-backup.json")
    }
}

/// Supports one-tap export directly into iCloud Drive / Files via SwiftUI `.fileExporter`
struct ImpulseBackupFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data

    init(document: ImpulseBackupDocument) {
        self.data = (try? document.encodeJSONData()) ?? Data()
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
