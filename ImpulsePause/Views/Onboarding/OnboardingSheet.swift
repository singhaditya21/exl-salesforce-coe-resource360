import SwiftUI

struct OnboardingSheet: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage(PausePreferences.StorageKey.hourlyRate) private var hourlyRate: Double = 40.0
    @AppStorage(PausePreferences.StorageKey.currencyCode) private var currencyCode: String = PausePreferences.defaultCurrencyCode
    @AppStorage(PausePreferences.StorageKey.useSmartTiers) private var useSmartTiers: Bool = true
    @AppStorage(PausePreferences.StorageKey.savingsGoalTitle) private var savingsGoalTitle: String = "Freedom Buffer"
    @AppStorage(PausePreferences.StorageKey.savingsGoalAmount) private var savingsGoalAmount: Double = 1000.0
    @AppStorage(PausePreferences.StorageKey.hasCompletedOnboarding) private var hasCompletedOnboarding: Bool = false

    @State private var monthlyPayInput: String = ""
    @State private var showMonthlyCalculator: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(Color.teal.opacity(0.16))
                                .frame(width: 76, height: 76)
                            Image(systemName: "hourglass.badge.plus")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundStyle(.teal)
                        }

                        Text("Welcome to Impulse Pause")
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)

                        Text("Turn sudden shopping urges into calm, intentional decisions—100% offline on your iPhone.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)

                    VStack(spacing: 14) {
                        featureRow(
                            symbol: "briefcase.fill",
                            title: "See the True Labor Cost",
                            subtitle: "Every price translates instantly into hours of your own work."
                        )
                        featureRow(
                            symbol: "timer",
                            title: "Cool Off for 24h to 30d",
                            subtitle: "Smart Tiers suggest longer pauses for bigger purchases."
                        )
                        featureRow(
                            symbol: "checkmark.seal.fill",
                            title: "Bank What You Skip",
                            subtitle: "Skipped urges fund your personal savings goal guilt-free."
                        )
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color(.secondarySystemGroupedBackground))
                    )

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Quick Personal Setup")
                            .font(.headline)

                        HStack {
                            Text("Currency")
                                .font(.subheadline)
                            Spacer()
                            Picker("Currency", selection: $currencyCode) {
                                ForEach(PausePreferences.supportedCurrencies, id: \.self) { code in
                                    Text(code).tag(code)
                                }
                            }
                            .pickerStyle(.menu)
                        }

                        Divider()

                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("After-Tax Hourly Rate")
                                    .font(.subheadline)
                                Button(showMonthlyCalculator ? "Hide monthly pay helper" : "Estimate from monthly pay") {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        showMonthlyCalculator.toggle()
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.teal)
                            }

                            Spacer()

                            TextField("40", value: $hourlyRate, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .font(.headline.monospacedDigit())
                                .frame(width: 84)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }

                        if showMonthlyCalculator {
                            HStack(spacing: 8) {
                                TextField("Monthly take-home pay", text: $monthlyPayInput)
                                    .keyboardType(.decimalPad)
                                    .font(.subheadline)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                                Button("Apply") {
                                    if let monthly = Double(monthlyPayInput), monthly > 0 {
                                        hourlyRate = PausePreferences.hourlyRateFromMonthlyTakeHome(monthly)
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.teal)
                                .font(.caption.weight(.semibold))
                            }
                        }

                        Divider()

                        HStack {
                            Text("Goal Name")
                                .font(.subheadline)
                            Spacer()
                            TextField("Freedom Buffer", text: $savingsGoalTitle)
                                .multilineTextAlignment(.trailing)
                                .font(.subheadline.weight(.medium))
                        }

                        HStack {
                            Text("Savings Target")
                                .font(.subheadline)
                            Spacer()
                            TextField("1000", value: $savingsGoalAmount, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .font(.subheadline.monospacedDigit().weight(.semibold))
                                .frame(width: 96)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }

                        Divider()

                        Toggle("Smart Cooldown Tiers", isOn: $useSmartTiers)
                            .font(.subheadline)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color(.secondarySystemGroupedBackground))
                    )
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 0) {
                    Divider()
                    Button {
                        hourlyRate = max(1.0, hourlyRate)
                        savingsGoalAmount = max(0.0, savingsGoalAmount)
                        hasCompletedOnboarding = true
                        dismiss()
                    } label: {
                        Text("Start Pausing Impulses")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)
                    .accessibilityIdentifier("onboardingStartButton")
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 8)
                }
                .background(.ultraThinMaterial)
            }
            .interactiveDismissDisabled(!hasCompletedOnboarding)
        }
    }

    private func featureRow(symbol: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.teal)
                .frame(width: 34, height: 34)
                .background(Color.teal.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }
}
