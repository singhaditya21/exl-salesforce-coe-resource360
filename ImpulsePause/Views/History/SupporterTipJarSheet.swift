import StoreKit
import SwiftUI

struct SupporterTipJarSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = SupporterStore.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(Color.teal.opacity(0.16))
                                .frame(width: 72, height: 72)
                            Image(systemName: store.hasLifetimeSupporterBadge ? "crown.fill" : "heart.fill")
                                .font(.system(size: 32, weight: .bold))
                                .foregroundStyle(.teal)
                        }

                        Text(store.hasLifetimeSupporterBadge ? "Thank You, Indie Supporter!" : "100% Free, Offline & Ad-Free")
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)

                        Text("Every feature in Impulse Pause is unlocked for everyone with zero subscriptions, zero ads, and zero data tracking. If Impulse Pause helped you save money, you can optionally tip or unlock the Lifetime Supporter Badge.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)

                    if let statusMessage = store.statusMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(.teal)
                            Text(statusMessage)
                                .font(.footnote.weight(.medium))
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    VStack(spacing: 10) {
                        if store.isLoadingProducts {
                            ProgressView("Loading App Store options...")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 24)
                        } else if store.products.isEmpty {
                            VStack(spacing: 6) {
                                Image(systemName: "bag.badge.questionmark")
                                    .font(.title3)
                                    .foregroundStyle(.secondary)
                                Text("Tip Jar options will appear here once published on the App Store.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                        } else {
                            ForEach(store.products, id: \.id) { product in
                                productRow(product)
                            }
                        }
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color(.secondarySystemGroupedBackground))
                    )

                    Button {
                        Task {
                            await store.restorePurchases()
                        }
                    } label: {
                        Label("Restore Previous Supporter Purchase", systemImage: "arrow.clockwise")
                            .font(.footnote.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("restorePurchasesButton")
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Indie Tip Jar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await store.loadProductsAndEntitlements()
            }
        }
    }

    private func productRow(_ product: Product) -> some View {
        let isLifetime = product.id == SupporterStore.ProductID.lifetimeSupporter
        let alreadyOwned = isLifetime && store.hasLifetimeSupporterBadge
        let isPurchasing = store.purchaseInFlightID == product.id

        return HStack(spacing: 12) {
            Image(systemName: isLifetime ? "crown.fill" : "cup.and.saucer.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isLifetime ? .orange : .teal)
                .frame(width: 38, height: 38)
                .background((isLifetime ? Color.orange : Color.teal).opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(product.displayName)
                    .font(.subheadline.weight(.semibold))
                Text(product.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 6)

            if alreadyOwned {
                Label("Unlocked", systemImage: "checkmark.seal.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.teal)
            } else {
                Button {
                    Task {
                        await store.purchase(product)
                    }
                } label: {
                    if isPurchasing {
                        ProgressView()
                    } else {
                        Text(product.displayPrice)
                            .font(.subheadline.bold().monospacedDigit())
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(isLifetime ? .orange : .teal)
                .disabled(isPurchasing)
            }
        }
        .padding(.vertical, 4)
    }
}
