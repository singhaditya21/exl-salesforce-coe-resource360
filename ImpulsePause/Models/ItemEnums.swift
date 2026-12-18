import Foundation
import SwiftUI

enum ItemCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case tech
    case apparel
    case home
    case food
    case hobbies
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tech: return "Tech & Gadgets"
        case .apparel: return "Clothes & Style"
        case .home: return "Home & Kitchen"
        case .food: return "Dining & Treats"
        case .hobbies: return "Hobbies & Games"
        case .other: return "Other"
        }
    }

    var shortTitle: String {
        switch self {
        case .tech: return "Tech"
        case .apparel: return "Style"
        case .home: return "Home"
        case .food: return "Dining"
        case .hobbies: return "Hobbies"
        case .other: return "Other"
        }
    }

    var symbolName: String {
        switch self {
        case .tech: return "desktopcomputer"
        case .apparel: return "tshirt.fill"
        case .home: return "lamp.table.fill"
        case .food: return "cup.and.saucer.fill"
        case .hobbies: return "gamecontroller.fill"
        case .other: return "sparkles"
        }
    }

    var tint: Color {
        switch self {
        case .tech: return .cyan
        case .apparel: return .pink
        case .home: return .orange
        case .food: return .mint
        case .hobbies: return .indigo
        case .other: return .teal
        }
    }
}

enum ImpulseTrigger: String, Codable, CaseIterable, Identifiable, Sendable {
    case saleFomo
    case lateNight
    case bored
    case stressed
    case socialMedia
    case upgrade

    var id: String { rawValue }

    var title: String {
        switch self {
        case .saleFomo: return "Sale / FOMO"
        case .lateNight: return "Late Night"
        case .bored: return "Boredom"
        case .stressed: return "Stress Relief"
        case .socialMedia: return "Social / Ad"
        case .upgrade: return "Practical Upgrade"
        }
    }

    var symbolName: String {
        switch self {
        case .saleFomo: return "tag.fill"
        case .lateNight: return "moon.stars.fill"
        case .bored: return "hourglass"
        case .stressed: return "bolt.heart.fill"
        case .socialMedia: return "iphone.radiowaves.left.and.right"
        case .upgrade: return "wrench.and.screwdriver.fill"
        }
    }
}

enum DurationPreset: Int, CaseIterable, Identifiable, Sendable {
    case hours24 = 24
    case hours72 = 72
    case days7 = 168
    case days30 = 720

    var id: Int { rawValue }
    var hours: Int { rawValue }

    var shortLabel: String {
        switch self {
        case .hours24: return "24h"
        case .hours72: return "72h"
        case .days7: return "7d"
        case .days30: return "30d"
        }
    }

    var subtitle: String {
        switch self {
        case .hours24: return "Quick treat"
        case .hours72: return "Classic rule"
        case .days7: return "Mid-ticket"
        case .days30: return "Major buy"
        }
    }
}

enum ResolutionStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case cooling
    case skipped
    case boughtMindfully
    case boughtEarly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cooling: return "Cooling Off"
        case .skipped: return "Skipped & Saved"
        case .boughtMindfully: return "Mindful Buy"
        case .boughtEarly: return "Bought Early"
        }
    }

    var isResolved: Bool {
        self != .cooling
    }

    var isPurchased: Bool {
        self == .boughtMindfully || self == .boughtEarly
    }
}

enum PurchaseReflection: String, Codable, CaseIterable, Identifiable, Sendable {
    case worthIt
    case regretted

    var id: String { rawValue }

    var title: String {
        switch self {
        case .worthIt: return "Worth It"
        case .regretted: return "Regretted"
        }
    }

    var symbolName: String {
        switch self {
        case .worthIt: return "hand.thumbsup.fill"
        case .regretted: return "hand.thumbsdown.fill"
        }
    }

    var tint: Color {
        switch self {
        case .worthIt: return .teal
        case .regretted: return .red
        }
    }
}

enum ItemDisplayState: String, Equatable, Sendable {
    case cooling
    case readyToDecide
    case skipped
    case boughtMindfully
    case boughtEarly

    var badgeTitle: String {
        switch self {
        case .cooling: return "Cooling Off"
        case .readyToDecide: return "Ready to Decide"
        case .skipped: return "Saved"
        case .boughtMindfully: return "Mindful Buy"
        case .boughtEarly: return "Bought Early"
        }
    }
}

struct GoalBucket: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var title: String
    var targetAmount: Double
    var symbolName: String

    init(
        id: UUID = UUID(),
        title: String,
        targetAmount: Double,
        symbolName: String = "flag.checkered"
    ) {
        self.id = id
        self.title = title
        self.targetAmount = max(1, targetAmount)
        self.symbolName = symbolName
    }

    static let defaultBuckets: [GoalBucket] = [
        GoalBucket(title: "Freedom Buffer", targetAmount: 1000, symbolName: "shield.lefthalf.filled"),
        GoalBucket(title: "Trip Fund", targetAmount: 600, symbolName: "airplane"),
        GoalBucket(title: "Dream Upgrade", targetAmount: 400, symbolName: "sparkles")
    ]
}
