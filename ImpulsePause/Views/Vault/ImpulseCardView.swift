import SwiftUI
import UIKit

struct ImpulseCardView: View {
    let item: ImpulseItem
    let now: Date
    let preferences: PausePreferences
    let isRedacted: Bool
    let onSkip: () -> Void
    let onSnooze48h: () -> Void
    let onBought: () -> Void

    private var isReady: Bool {
        item.isReadyToDecide(at: now)
    }

    private var progress: Double {
        item.progressFraction(at: now)
    }

    private var remainingText: String {
        PauseFormatters.remainingDuration(item.remainingSeconds(at: now))
    }

    private var compoundedFutureText: String {
        let fv = preferences.compoundedFutureValue(for: item.price)
        return "\(preferences.compoundingYears)yr: " + PauseFormatters.currency(fv, currencyCode: preferences.currencyCode, redacted: isRedacted)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                if let data = item.photoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                } else {
                    CountdownRingView(
                        progress: progress,
                        isReady: isReady,
                        symbolName: item.category.symbolName,
                        tint: item.category.tint,
                        size: 46
                    )
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 6) {
                        Label(item.category.shortTitle, systemImage: item.category.symbolName)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(item.category.tint)

                        Text("·")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(item.trigger.title)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(PauseFormatters.currency(item.price, currencyCode: preferences.currencyCode, redacted: isRedacted))
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.primary)

                    Text(PauseFormatters.hoursSummary(preferences.workHours(for: item.price), redacted: isRedacted) + " work")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)

                    Text(compoundedFutureText)
                        .font(.caption2.monospacedDigit().weight(.medium))
                        .foregroundStyle(.teal)
                }
            }

            if isReady {
                HStack(spacing: 8) {
                    Button(action: onSkip) {
                        Label("Skip & Save", systemImage: "checkmark.seal.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)

                    Button(action: onSnooze48h) {
                        Text("+48h")
                            .font(.subheadline.weight(.medium))
                    }
                    .buttonStyle(.bordered)

                    Button(action: onBought) {
                        Text("Bought")
                            .font(.subheadline.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                VStack(spacing: 6) {
                    ProgressView(value: progress)
                        .tint(item.category.tint)

                    HStack {
                        Label(remainingText, systemImage: "timer")
                            .font(.caption.monospacedDigit().weight(.medium))
                            .foregroundStyle(.secondary)

                        Spacer()

                        if item.snoozeCount > 0 {
                            Text("Snoozed \(item.snoozeCount)×")
                                .font(.caption2.weight(.medium))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.14), in: Capsule())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(isReady ? Color.orange.opacity(0.55) : Color.primary.opacity(0.06), lineWidth: isReady ? 1.5 : 1)
        )
    }
}
