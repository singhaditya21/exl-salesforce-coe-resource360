import Charts
import SwiftData
import SwiftUI

struct InsightsView: View {
    @Query(sort: \ImpulseItem.createdAt, order: .reverse) private var items: [ImpulseItem]

    let preferences: PausePreferences
    @Binding var isRedacted: Bool

    var body: some View {
        let summary = InsightsCalculator.summarize(items: items, preferences: preferences)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    heroCard(summary: summary)

                    goalBucketsCard(summary: summary)

                    worthItAndGuardrailCard(summary: summary)

                    monthlyChartCard(summary: summary)

                    if !summary.triggerBreakdowns.isEmpty {
                        triggerSection(summary: summary)
                    }

                    if !summary.categoryBreakdowns.isEmpty {
                        categorySection(summary: summary)
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Insights")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isRedacted.toggle()
                    } label: {
                        Image(systemName: isRedacted ? "eye.slash.fill" : "eye")
                    }
                    .accessibilityLabel(isRedacted ? "Show amounts" : "Hide amounts")
                }
            }
        }
    }

    private func heroCard(summary: InsightsSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Total Saved by Waiting")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            Text(PauseFormatters.currency(summary.totalSaved, currencyCode: preferences.currencyCode, redacted: isRedacted))
                .font(.system(size: 36, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.teal)
                .accessibilityIdentifier("insightsTotalSavedLabel")

            HStack(spacing: 6) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.indigo)
                Text("Compounds to **\(PauseFormatters.currency(summary.compoundedTotalSaved, currencyCode: preferences.currencyCode, redacted: isRedacted))** in \(preferences.compoundingYears) yrs at \(Int(preferences.annualReturnRatePercent))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                metricTile(
                    title: "Hours Saved",
                    value: PauseFormatters.hoursSummary(summary.workHoursReclaimed, redacted: isRedacted),
                    symbol: "briefcase.fill"
                )
                metricTile(
                    title: "Skip Rate",
                    value: "\(summary.skipRatePercent)%",
                    symbol: "shield.lefthalf.filled"
                )
                metricTile(
                    title: "Best Streak",
                    value: "\(summary.longestSkipStreak) skipped",
                    symbol: "trophy.fill"
                )
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private func goalBucketsCard(summary: InsightsSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Savings Goal Buckets")
                    .font(.headline)
                Spacer()
                Text("\(summary.bucketAllocations.filter(\.isCompleted).count)/\(summary.bucketAllocations.count) funded")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.teal)
            }

            ForEach(summary.bucketAllocations) { alloc in
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Label(alloc.bucket.title, systemImage: alloc.isCompleted ? "checkmark.seal.fill" : alloc.bucket.symbolName)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(alloc.isCompleted ? .teal : .primary)
                        Spacer()
                        Text("\(PauseFormatters.currency(Decimal(alloc.fundedAmount), currencyCode: preferences.currencyCode, redacted: isRedacted)) / \(PauseFormatters.currency(Decimal(alloc.bucket.targetAmount), currencyCode: preferences.currencyCode, redacted: isRedacted))")
                            .font(.caption.monospacedDigit().weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    ProgressView(value: alloc.progressFraction)
                        .tint(alloc.isCompleted ? .teal : .indigo)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private func worthItAndGuardrailCard(summary: InsightsSummary) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                metricTile(
                    title: "Worth-It Score",
                    value: summary.worthItScorePercent.map { "\($0)%" } ?? "—",
                    symbol: "hand.thumbsup.fill"
                )
                metricTile(
                    title: "Worth It / Regret",
                    value: "\(summary.worthItCount) / \(summary.regrettedCount)",
                    symbol: "sparkles"
                )
                metricTile(
                    title: "Mindful Spend",
                    value: PauseFormatters.currency(summary.totalMindfulSpent, currencyCode: preferences.currencyCode, redacted: isRedacted),
                    symbol: "checkmark.circle.fill"
                )
            }

            if let capFraction = summary.monthlyCapProgressFraction,
               let capRemaining = summary.monthlyCapRemaining,
               preferences.monthlyDiscretionaryCap > 0 {
                let capTint: Color = summary.isOverMonthlyCap ? .red : (capFraction >= 0.75 ? .orange : .blue)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("Monthly Spend Cap (\(PauseFormatters.currency(Decimal(preferences.monthlyDiscretionaryCap), currencyCode: preferences.currencyCode, redacted: isRedacted)))")
                            .font(.caption.weight(.semibold))
                        Spacer()
                        Text(summary.isOverMonthlyCap
                             ? "Over cap"
                             : "\(PauseFormatters.currency(capRemaining, currencyCode: preferences.currencyCode, redacted: isRedacted)) remaining")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(capTint)
                    }
                    ProgressView(value: capFraction)
                        .tint(capTint)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private func metricTile(title: String, value: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: symbol)
                .font(.caption)
                .foregroundStyle(.teal)
            Text(value)
                .font(.subheadline.bold().monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func monthlyChartCard(summary: InsightsSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("6-Month Restraint vs. Spend")
                    .font(.headline)
                Spacer()
                Text(preferences.currencyCode)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            if isRedacted {
                Text("Amounts hidden—tap the eye icon above to view chart totals.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 160)
            } else {
                Chart(summary.monthlyPoints) { point in
                    BarMark(
                        x: .value("Month", point.monthLabel),
                        y: .value("Amount", point.amount)
                    )
                    .foregroundStyle(by: .value("Outcome", point.series.rawValue))
                    .position(by: .value("Outcome", point.series.rawValue))
                    .cornerRadius(5)
                }
                .chartForegroundStyleScale([
                    "Saved": Color.teal,
                    "Bought": Color.secondary.opacity(0.45)
                ])
                .frame(height: 185)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private func triggerSection(summary: InsightsSummary) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Urge Triggers")
                .font(.headline)

            ForEach(summary.triggerBreakdowns) { row in
                HStack(spacing: 12) {
                    Image(systemName: row.trigger.symbolName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.teal)
                        .frame(width: 34, height: 34)
                        .background(Color.teal.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.trigger.title)
                            .font(.subheadline.weight(.semibold))
                        Text("\(row.totalCount) urge\(row.totalCount == 1 ? "" : "s") · \(row.skipRatePercent)% skipped")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(PauseFormatters.currency(row.savedAmount, currencyCode: preferences.currencyCode, redacted: isRedacted))
                            .font(.subheadline.bold().monospacedDigit())
                            .foregroundStyle(.teal)
                        Text("saved")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
            }
        }
    }

    private func categorySection(summary: InsightsSummary) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("By Category")
                .font(.headline)

            ForEach(summary.categoryBreakdowns) { row in
                HStack(spacing: 12) {
                    Image(systemName: row.category.symbolName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(row.category.tint)
                        .frame(width: 34, height: 34)
                        .background(row.category.tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.category.title)
                            .font(.subheadline.weight(.semibold))
                        Text("\(row.totalCount) item\(row.totalCount == 1 ? "" : "s") · \(row.skipRatePercent)% skipped")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text(PauseFormatters.currency(row.savedAmount, currencyCode: preferences.currencyCode, redacted: isRedacted))
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(.primary)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
            }
        }
    }
}
