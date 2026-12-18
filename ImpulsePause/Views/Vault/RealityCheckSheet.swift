import SwiftUI

struct RealityCheckSheet: View {
    @Environment(\.dismiss) private var dismiss

    let item: ImpulseItem
    let preferences: PausePreferences
    let onSkipAndSave: () -> Void
    let onConfirmBought: () -> Void

    @State private var ownsNoDuplicate = false
    @State private var hasSixMonthPlace = false
    @State private var prefersOverWorkHours = false

    private var allChecked: Bool {
        ownsNoDuplicate && hasSixMonthPlace && prefersOverWorkHours
    }

    private var futureCompoundedText: String {
        let fv = preferences.compoundedFutureValue(for: item.price)
        return PauseFormatters.currency(fv, currencyCode: preferences.currencyCode)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("3-Question Pre-Buy Reality Check")
                            .font(.title3.bold())

                        Text("Before logging **\(item.title)** (\(PauseFormatters.currency(item.price, currencyCode: preferences.currencyCode))) as purchased, pause 10 seconds to check:")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 12) {
                        checkRow(
                            isOn: $ownsNoDuplicate,
                            title: "No 80% Duplicate at Home",
                            subtitle: "I don't already own something that solves 80% of this need."
                        )

                        Divider()

                        checkRow(
                            isOn: $hasSixMonthPlace,
                            title: "Clear 6-Month Use & Space",
                            subtitle: "I know where this will live and how often I'll actually use it in 6 months."
                        )

                        Divider()

                        checkRow(
                            isOn: $prefersOverWorkHours,
                            title: "Worth the True Opportunity Cost",
                            subtitle: "I'd genuinely rather own this than keep \(preferences.formattedWorkHours(for: item.price)) (or \(futureCompoundedText) in \(preferences.compoundingYears) yrs)."
                        )
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color(.secondarySystemGroupedBackground))
                    )

                    VStack(spacing: 10) {
                        Button {
                            onSkipAndSave()
                            dismiss()
                        } label: {
                            Label("Actually, Skip & Bank \(PauseFormatters.currency(item.price, currencyCode: preferences.currencyCode))", systemImage: "checkmark.seal.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.teal)
                        .accessibilityIdentifier("realityCheckSkipButton")

                        Button {
                            onConfirmBought()
                            dismiss()
                        } label: {
                            Text(allChecked ? "Confirm Intentional Purchase" : "Log Purchase Anyway (30-Day Check-In Scheduled)")
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("realityCheckConfirmBuyButton")
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Reality Check")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func checkRow(isOn: Binding<Bool>, title: String, subtitle: String) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .tint(.teal)
    }
}
