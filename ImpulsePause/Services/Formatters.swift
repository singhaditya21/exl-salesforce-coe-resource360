import Foundation
import UIKit

enum PauseFormatters {
    static func currency(
        _ amount: Decimal,
        currencyCode: String,
        redacted: Bool = false
    ) -> String {
        if redacted {
            return "••••"
        }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        let doubleValue = NSDecimalNumber(decimal: amount).doubleValue
        if doubleValue == doubleValue.rounded() {
            formatter.maximumFractionDigits = 0
            formatter.minimumFractionDigits = 0
        } else {
            formatter.maximumFractionDigits = 2
            formatter.minimumFractionDigits = 2
        }
        return formatter.string(from: amount as NSDecimalNumber) ?? "\(currencyCode) \(amount)"
    }

    static func remainingDuration(_ seconds: TimeInterval) -> String {
        let clamped = max(0, Int(seconds.rounded()))
        if clamped == 0 {
            return "Ready now"
        }

        let days = clamped / 86_400
        let hours = (clamped % 86_400) / 3_600
        let minutes = (clamped % 3_600) / 60
        let secs = clamped % 60

        if days > 0 {
            return "\(days)d \(hours)h left"
        } else if hours > 0 {
            return "\(hours)h \(minutes)m left"
        } else if minutes > 0 {
            return "\(minutes)m \(secs)s left"
        } else {
            return "\(secs)s left"
        }
    }

    static func hoursSummary(_ hours: Double, redacted: Bool = false) -> String {
        if redacted {
            return "•• hrs"
        }
        if hours <= 0 {
            return "0 hrs"
        } else if hours < 1.0 {
            let mins = max(1, Int((hours * 60.0).rounded()))
            return "\(mins) min"
        } else {
            return String(format: "%.1f hrs", hours)
        }
    }
}

enum PhotoCompressor {
    static func compressJPEG(_ rawData: Data, maxDimension: CGFloat = 1024, quality: CGFloat = 0.78) -> Data? {
        guard let image = UIImage(data: rawData) else { return nil }
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }

        let maxSide = max(size.width, size.height)
        let scale = maxSide > maxDimension ? (maxDimension / maxSide) : 1.0
        let targetSize = CGSize(width: floor(size.width * scale), height: floor(size.height * scale))

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}
