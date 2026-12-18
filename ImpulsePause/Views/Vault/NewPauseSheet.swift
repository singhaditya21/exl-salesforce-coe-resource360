import PhotosUI
import SwiftData
import SwiftUI
import UIKit

struct NewPauseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let preferences: PausePreferences
    var editingItem: ImpulseItem? = nil

    @State private var title: String = ""
    @State private var priceText: String = ""
    @State private var selectedCategory: ItemCategory = .tech
    @State private var selectedTrigger: ImpulseTrigger = .saleFomo
    @State private var durationHours: Int = 72
    @State private var didManuallySelectDuration: Bool = false
    @State private var showCustomDurationStepper: Bool = false
    @State private var notes: String = ""
    @State private var sourceURLString: String = ""
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var compressedPhotoData: Data?
    @State private var showingPriceScanner: Bool = false
    @State private var didHydrateEditingState: Bool = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case price
        case title
        case notes
        case url
    }

    private var isEditing: Bool {
        editingItem != nil
    }

    private var parsedPrice: Decimal {
        let normalized = priceText.replacingOccurrences(of: ",", with: ".")
        guard let value = Decimal(string: normalized), value > 0 else { return 0 }
        return value
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedPrice > 0
    }

    private var formattedCustomDuration: String {
        if durationHours % 24 == 0 {
            let days = durationHours / 24
            return "\(days) day\(days == 1 ? "" : "s") (\(durationHours)h)"
        }
        return "\(durationHours) hours"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center) {
                            Text(currencySymbol(for: preferences.currencyCode))
                                .font(.title.bold())
                                .foregroundStyle(.secondary)

                            TextField("0", text: $priceText)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                                .focused($focusedField, equals: .price)
                                .accessibilityIdentifier("priceTextField")

                            Spacer()

                            Button {
                                showingPriceScanner = true
                            } label: {
                                Label("Scan Tag", systemImage: "camera.viewfinder")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.bordered)
                            .tint(.teal)
                            .accessibilityIdentifier("openPriceScannerButton")
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                HStack(spacing: 5) {
                                    Image(systemName: "briefcase.fill")
                                        .font(.caption2)
                                        .foregroundStyle(.teal)
                                    Text(parsedPrice > 0 ? "Costs \(preferences.formattedWorkHours(for: parsedPrice))" : "Enter a price to see work-hours cost")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(parsedPrice > 0 ? .primary : .secondary)
                                        .accessibilityIdentifier("liveWorkHoursLabel")
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.teal.opacity(0.12), in: Capsule())

                                if parsedPrice > 0 {
                                    let futureVal = preferences.compoundedFutureValue(for: parsedPrice)
                                    HStack(spacing: 5) {
                                        Image(systemName: "chart.line.uptrend.xyaxis")
                                            .font(.caption2)
                                            .foregroundStyle(.indigo)
                                        Text("\(preferences.compoundingYears)yr @ \(Int(preferences.annualReturnRatePercent))%: \(PauseFormatters.currency(futureVal, currencyCode: preferences.currencyCode))")
                                            .font(.caption.weight(.medium).monospacedDigit())
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.indigo.opacity(0.12), in: Capsule())
                                    .accessibilityIdentifier("liveCompoundedLabel")
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)

                    TextField("What are you tempted to buy?", text: $title)
                        .font(.body.weight(.medium))
                        .focused($focusedField, equals: .title)
                        .accessibilityIdentifier("titleTextField")
                } header: {
                    Text("Item, Labor & Opportunity Cost")
                }

                if editingItem == nil || editingItem?.status == .cooling {
                    Section {
                        HStack(spacing: 8) {
                            ForEach(DurationPreset.allCases) { preset in
                                let isSelected = durationHours == preset.hours
                                Button {
                                    durationHours = preset.hours
                                    didManuallySelectDuration = true
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(preset.shortLabel)
                                            .font(.subheadline.weight(.bold))
                                        Text(preset.subtitle)
                                            .font(.caption2)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(isSelected ? Color.teal : Color(.tertiarySystemGroupedBackground))
                                    )
                                    .foregroundStyle(isSelected ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)

                        DisclosureGroup("Custom Duration: \(formattedCustomDuration)", isExpanded: $showCustomDurationStepper) {
                            Stepper(value: Binding(
                                get: { durationHours },
                                set: { newVal in
                                    durationHours = max(1, min(2160, newVal))
                                    didManuallySelectDuration = true
                                }
                            ), in: 1...2160, step: durationHours >= 48 ? 24 : 6) {
                                Text(formattedCustomDuration)
                                    .font(.subheadline.monospacedDigit())
                            }
                        }
                        .font(.footnote.weight(.medium))
                    } header: {
                        Text("Cooling-Off Window")
                    } footer: {
                        if preferences.useSmartTiers && !didManuallySelectDuration && !isEditing {
                            Text("Auto-selected using Smart Cooldown Tiers based on price.")
                        }
                    }
                }

                Section("Category") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(ItemCategory.allCases) { category in
                            let selected = selectedCategory == category
                            Button {
                                selectedCategory = category
                            } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: category.symbolName)
                                        .font(.subheadline.weight(.semibold))
                                    Text(category.shortTitle)
                                        .font(.caption.weight(.medium))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(selected ? category.tint.opacity(0.2) : Color(.tertiarySystemGroupedBackground))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(selected ? category.tint : .clear, lineWidth: 1.5)
                                )
                                .foregroundStyle(selected ? category.tint : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }

                Section("What triggered this urge?") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(ImpulseTrigger.allCases) { trigger in
                            let selected = selectedTrigger == trigger
                            Button {
                                selectedTrigger = trigger
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: trigger.symbolName)
                                        .font(.caption)
                                    Text(trigger.title)
                                        .font(.caption.weight(.medium))
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 9)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(selected ? Color.teal.opacity(0.18) : Color(.tertiarySystemGroupedBackground))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(selected ? Color.teal : .clear, lineWidth: 1.5)
                                )
                                .foregroundStyle(selected ? .teal : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }

                Section("Optional Context") {
                    let currentPhotoData = compressedPhotoData
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        HStack {
                            Label(currentPhotoData == nil ? "Attach Item Photo" : "Change Item Photo", systemImage: "photo.on.rectangle")
                            Spacer()
                            if let data = currentPhotoData, let uiImage = UIImage(data: data) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 38, height: 38)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                        }
                    }

                    if compressedPhotoData != nil {
                        Button("Remove Photo", role: .destructive) {
                            selectedPhotoItem = nil
                            compressedPhotoData = nil
                        }
                    }

                    TextField("Store or product URL (optional)", text: $sourceURLString)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .url)

                    TextField("Quick note (why I want it, or what I already own)...", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                        .focused($focusedField, equals: .notes)
                        .accessibilityIdentifier("notesTextField")
                }
            }
            .navigationTitle(isEditing ? "Edit Pause" : "New Pause")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Start Timer") {
                        saveItem()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                    .accessibilityIdentifier("savePauseButton")
                }
            }
            .sheet(isPresented: $showingPriceScanner) {
                PriceScannerSheet(preferences: preferences) { scannedPrice, suggestedTitle in
                    let doubleVal = NSDecimalNumber(decimal: scannedPrice).doubleValue
                    priceText = doubleVal == doubleVal.rounded() ? String(Int(doubleVal)) : String(format: "%.2f", doubleVal)
                    if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let suggestedTitle {
                        title = suggestedTitle
                    }
                }
            }
            .onAppear {
                guard !didHydrateEditingState else { return }
                didHydrateEditingState = true
                if let editingItem {
                    title = editingItem.title
                    let amount = editingItem.priceDouble
                    priceText = amount == amount.rounded() ? String(Int(amount)) : String(format: "%.2f", amount)
                    selectedCategory = editingItem.category
                    selectedTrigger = editingItem.trigger
                    durationHours = editingItem.activeCooldownWindowHours
                    didManuallySelectDuration = true
                    notes = editingItem.notes
                    sourceURLString = editingItem.sourceURLString ?? ""
                    compressedPhotoData = editingItem.photoData
                } else {
                    durationHours = preferences.defaultDurationHours
                    focusedField = .price
                }
            }
            .onChange(of: priceText) { _, _ in
                guard !isEditing, !didManuallySelectDuration, parsedPrice > 0 else { return }
                durationHours = preferences.suggestedDurationHours(for: parsedPrice)
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let rawData = try? await newItem.loadTransferable(type: Data.self) {
                        let compressed = PhotoCompressor.compressJPEG(rawData)
                        await MainActor.run {
                            compressedPhotoData = compressed
                        }
                    }
                }
            }
        }
    }

    private func currencySymbol(for code: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        return formatter.currencySymbol ?? code
    }

    private func saveItem() {
        let cleanedURL = sourceURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetItem: ImpulseItem
        if let editingItem {
            editingItem.updateDetails(
                title: title,
                price: parsedPrice,
                category: selectedCategory,
                trigger: selectedTrigger,
                durationHours: editingItem.status == .cooling ? durationHours : nil,
                notes: notes,
                sourceURLString: cleanedURL,
                photoData: compressedPhotoData
            )
            targetItem = editingItem
        } else {
            let created = ImpulseItem(
                title: title,
                price: parsedPrice,
                category: selectedCategory,
                trigger: selectedTrigger,
                createdAt: .now,
                durationHours: durationHours,
                notes: notes,
                sourceURLString: cleanedURL.isEmpty ? nil : cleanedURL,
                photoData: compressedPhotoData
            )
            modelContext.insert(created)
            targetItem = created
        }

        try? modelContext.save()

        Task {
            await LocalNotificationScheduler.shared.scheduleUnlockNotification(
                for: targetItem,
                currencyCode: preferences.currencyCode,
                enabled: preferences.notificationsEnabled
            )
        }
        dismiss()
    }
}
