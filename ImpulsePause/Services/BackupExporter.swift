import CoreTransferable
import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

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

    static func decode(from data: Data) throws -> ImpulseBackupDocument {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(ImpulseBackupDocument.self, from: data)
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

        for record in document.items {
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
