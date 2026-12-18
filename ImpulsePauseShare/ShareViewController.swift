import Foundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import WidgetKit

@objc(ShareViewController)
final class ShareViewController: UIViewController {
    private let viewModel = ShareCaptureViewModel()

    override func viewDidLoad() {
        super.viewDidLoad()

        let rootView = ShareQuickPauseView(
            viewModel: viewModel,
            onCancel: { [weak self] in
                self?.extensionContext?.cancelRequest(withError: NSError(domain: "com.adityasingh.ImpulsePause.Share", code: 0))
            },
            onSave: { [weak self] in
                self?.viewModel.enqueueToAppGroup()
                self?.extensionContext?.completeRequest(returningItems: nil)
            }
        )

        let hosting = UIHostingController(rootView: rootView)
        addChild(hosting)
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hosting.view)
        NSLayoutConstraint.activate([
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hosting.didMove(toParent: self)

        extractSharedContent()
    }

    private func extractSharedContent() {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else { return }

        for item in items {
            if let attributed = item.attributedContentText?.string, !attributed.isEmpty {
                viewModel.ingestRawText(attributed)
            }
            guard let attachments = item.attachments else { continue }
            for provider in attachments {
                if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                    provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { [weak self] value, _ in
                        let resolvedURL: URL? = (value as? URL) ?? ((value as? String).flatMap(URL.init(string:)))
                        if let resolvedURL {
                            Task { @MainActor in
                                self?.viewModel.ingestURL(resolvedURL)
                            }
                        }
                    }
                } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { [weak self] value, _ in
                        if let text = value as? String {
                            Task { @MainActor in
                                self?.viewModel.ingestRawText(text)
                            }
                        }
                    }
                }
            }
        }
    }
}

@MainActor
@Observable
final class ShareCaptureViewModel {
    static let appGroupID = "group.com.adityasingh.ImpulsePause"
    static let queueFileName = "shared-action-inbox.json"

    var title: String = ""
    var priceText: String = ""
    var durationHours: Int = 72
    var categoryRaw: String = "other"
    var sourceURLString: String = ""
    var notes: String = ""
    var hourlyRate: Double = 40.0

    var parsedPrice: Decimal {
        let normalized = priceText.replacingOccurrences(of: ",", with: ".")
        return Decimal(string: normalized) ?? 0
    }

    var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedPrice > 0
    }

    var workHoursLabel: String {
        let amount = NSDecimalNumber(decimal: parsedPrice).doubleValue
        guard amount > 0 else { return "Enter price to see work-hours cost" }
        let hours = amount / max(1.0, hourlyRate)
        return String(format: "Costs %.1f hrs of your work", hours)
    }

    func ingestURL(_ url: URL) {
        if sourceURLString.isEmpty {
            sourceURLString = url.absoluteString
        }
        if title.isEmpty {
            let host = url.host()?.replacingOccurrences(of: "www.", with: "") ?? "Shared Item"
            let slug = url.lastPathComponent
                .replacingOccurrences(of: "-", with: " ")
                .replacingOccurrences(of: "_", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            title = (slug.isEmpty || slug == "/") ? "Item from \(host)" : slug.capitalized
        }
    }

    func ingestRawText(_ text: String) {
        let lines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if title.isEmpty, let firstNonURL = lines.first(where: { !$0.lowercased().hasPrefix("http") }) {
            title = String(firstNonURL.prefix(70))
        }

        if priceText.isEmpty {
            let pattern = #"(?:[$€£₹¥])\s*\d{1,5}(?:,\d{3})*(?:\.\d{2})?"#
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..<text.endIndex, in: text)),
               let range = Range(match.range, in: text) {
                let digits = String(text[range])
                    .replacingOccurrences(of: ",", with: "")
                    .filter { "0123456789.".contains($0) }
                if !digits.isEmpty {
                    priceText = digits
                }
            }
        }
    }

    func enqueueToAppGroup() {
        let scaled = (parsedPrice as NSDecimalNumber).multiplying(byPowerOf10: 2).rounding(accordingToBehavior: nil)
        let cents = max(0, scaled.int64Value)

        let record = SharePendingImpulse(
            id: UUID(),
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            priceCents: cents,
            categoryRaw: categoryRaw,
            triggerRaw: "socialMedia",
            durationHours: durationHours,
            notes: notes,
            sourceURLString: sourceURLString.isEmpty ? nil : sourceURLString,
            createdAt: .now
        )

        guard let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID) else {
            return
        }
        let fileURL = groupURL.appendingPathComponent(Self.queueFileName)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        var envelope: ShareQueueEnvelope
        if let data = try? Data(contentsOf: fileURL),
           let existing = try? decoder.decode(ShareQueueEnvelope.self, from: data) {
            envelope = existing
        } else {
            envelope = ShareQueueEnvelope(pendingImpulses: [], pendingWidgetActions: [])
        }
        envelope.pendingImpulses.append(record)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let out = try? encoder.encode(envelope) {
            try? out.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}

private struct SharePendingImpulse: Codable, Sendable {
    let id: UUID
    let title: String
    let priceCents: Int64
    let categoryRaw: String
    let triggerRaw: String
    let durationHours: Int
    let notes: String
    let sourceURLString: String?
    let createdAt: Date
}

private enum ShareWidgetActionStub: Codable, Sendable {
    case skipItem(id: UUID, actedAt: Date)
    case snoozeItem(id: UUID, hours: Int, actedAt: Date)
}

private struct ShareQueueEnvelope: Codable, Sendable {
    var pendingImpulses: [SharePendingImpulse]
    var pendingWidgetActions: [ShareWidgetActionStub]
}

struct ShareQuickPauseView: View {
    @Bindable var viewModel: ShareCaptureViewModel
    let onCancel: () -> Void
    let onSave: () -> Void

    private let durations = [(24, "24h"), (72, "72h"), (168, "7d"), (720, "30d")]

    var body: some View {
        NavigationStack {
            Form {
                Section("Pause Shared Product") {
                    TextField("Item name", text: $viewModel.title)
                        .font(.body.weight(.semibold))

                    HStack {
                        Text("Price")
                            .foregroundStyle(.secondary)
                        Spacer()
                        TextField("0", text: $viewModel.priceText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.title3.bold().monospacedDigit())
                    }

                    Label(viewModel.workHoursLabel, systemImage: "briefcase.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.teal)
                }

                Section("Cooling-Off Window") {
                    HStack(spacing: 8) {
                        ForEach(durations, id: \.0) { hours, label in
                            let selected = viewModel.durationHours == hours
                            Button {
                                viewModel.durationHours = hours
                            } label: {
                                Text(label)
                                    .font(.subheadline.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(selected ? Color.teal : Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .foregroundStyle(selected ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if !viewModel.sourceURLString.isEmpty {
                    Section("Source Link") {
                        Text(viewModel.sourceURLString)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
            }
            .navigationTitle("Impulse Pause")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Pause Item", action: onSave)
                        .fontWeight(.semibold)
                        .disabled(!viewModel.canSave)
                }
            }
        }
    }
}
