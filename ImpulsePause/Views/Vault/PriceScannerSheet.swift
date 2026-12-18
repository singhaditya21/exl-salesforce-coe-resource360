import SwiftUI
import VisionKit

struct PriceScannerSheet: View {
    @Environment(\.dismiss) private var dismiss

    let preferences: PausePreferences
    let onApplyScan: (_ price: Decimal, _ suggestedTitle: String?) -> Void

    @State private var scannedPrice: Decimal?
    @State private var scannedTitle: String?
    @State private var manualTagPasteText: String = ""

    private var isHardwareScannerAvailable: Bool {
        DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if isHardwareScannerAvailable {
                    ZStack(alignment: .bottom) {
                        LiveTextDataScannerRepresentable { lines in
                            let parsed = PriceTextParser.parse(lines: lines)
                            if let price = parsed.price {
                                scannedPrice = price
                            }
                            if let title = parsed.suggestedTitle, scannedTitle == nil {
                                scannedTitle = title
                            }
                        }
                        .ignoresSafeArea(edges: .bottom)

                        scannerOverlayCard
                            .padding(16)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 18) {
                            VStack(spacing: 10) {
                                Image(systemName: "camera.viewfinder")
                                    .font(.system(size: 44, weight: .semibold))
                                    .foregroundStyle(.teal)

                                Text("In-Store Price Tag Scanner")
                                    .font(.title3.bold())

                                Text("On a physical iPhone, live camera OCR reads store shelf tags automatically. Here you can paste tag text or simulate an in-store shelf scan.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(.top, 12)

                            VStack(alignment: .leading, spacing: 10) {
                                Text("Paste or Type Shelf Tag Text")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)

                                TextField("e.g. Noise Cancelling Earbuds\n$179.99", text: $manualTagPasteText, axis: .vertical)
                                    .lineLimit(2...4)
                                    .padding(12)
                                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .onChange(of: manualTagPasteText) { _, newValue in
                                        let parsed = PriceTextParser.parse(rawText: newValue)
                                        scannedPrice = parsed.price
                                        scannedTitle = parsed.suggestedTitle
                                    }

                                Button {
                                    manualTagPasteText = "Portable Bluetooth Speaker\n$179.99"
                                    let parsed = PriceTextParser.parse(rawText: manualTagPasteText)
                                    scannedPrice = parsed.price
                                    scannedTitle = parsed.suggestedTitle
                                } label: {
                                    Label("Simulate Shelf Tag ($179.99)", systemImage: "viewfinder")
                                        .font(.caption.weight(.semibold))
                                }
                                .buttonStyle(.bordered)
                                .tint(.teal)
                                .accessibilityIdentifier("simulateShelfTagButton")
                            }
                            .padding(16)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                            scannerOverlayCard
                        }
                        .padding(16)
                    }
                    .background(Color(.systemGroupedBackground))
                }
            }
            .navigationTitle("Scan Price Tag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var scannerOverlayCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let price = scannedPrice {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let title = scannedTitle {
                            Text(title)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                        } else {
                            Text("Detected Price Tag")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }

                        Text(PauseFormatters.currency(price, currencyCode: preferences.currencyCode))
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(.primary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text(preferences.formattedWorkHours(for: price))
                            .font(.caption.weight(.bold).monospacedDigit())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.teal.opacity(0.16), in: Capsule())
                            .foregroundStyle(.teal)

                        let futureVal = preferences.compoundedFutureValue(for: price)
                        Text("\(preferences.compoundingYears)yr value: \(PauseFormatters.currency(futureVal, currencyCode: preferences.currencyCode))")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                Button {
                    onApplyScan(price, scannedTitle)
                    dismiss()
                } label: {
                    Label("Use Scanned Price", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(.teal)
                .accessibilityIdentifier("applyScannedPriceButton")
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "text.viewfinder")
                        .font(.title3)
                        .foregroundStyle(.teal)
                    Text("Point at a price tag to see instant work-hours & \(preferences.compoundingYears)-year compounded cost.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

@MainActor
private struct LiveTextDataScannerRepresentable: UIViewControllerRepresentable {
    let onRecognizedLines: ([String]) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onRecognizedLines: onRecognizedLines)
    }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let controller = DataScannerViewController(
            recognizedDataTypes: [.text()],
            qualityLevel: .balanced,
            recognizesMultipleItems: true,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        controller.delegate = context.coordinator
        try? controller.startScanning()
        return controller
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        if !uiViewController.isScanning {
            try? uiViewController.startScanning()
        }
    }

    static func dismantleUIViewController(_ uiViewController: DataScannerViewController, coordinator: Coordinator) {
        uiViewController.stopScanning()
    }

    @MainActor
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onRecognizedLines: ([String]) -> Void

        init(onRecognizedLines: @escaping ([String]) -> Void) {
            self.onRecognizedLines = onRecognizedLines
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            publishText(from: allItems)
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            publishText(from: [item])
        }

        private func publishText(from items: [RecognizedItem]) {
            let lines: [String] = items.compactMap { item in
                if case let .text(text) = item {
                    return text.transcript
                }
                return nil
            }
            if !lines.isEmpty {
                onRecognizedLines(lines)
            }
        }
    }
}
