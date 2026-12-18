import Foundation

struct ParsedPriceScan: Equatable, Sendable {
    let price: Decimal?
    let suggestedTitle: String?
}

enum PriceTextParser {
    /// Extracts the most likely retail price and product label from OCR lines or shared product text
    static func parse(lines: [String]) -> ParsedPriceScan {
        let cleanedLines = lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var detectedPrices: [(amount: Decimal, hasCurrencySymbol: Bool)] = []
        var candidateTitles: [String] = []

        // Matches currency-prefixed prices ($149, ₹2,499, USD 89.50) or decimal prices (129.95)
        let pattern = #"(?:[$€£₹¥]|\b(?:USD|EUR|GBP|INR|CAD|AUD))\s*\d{1,6}(?:,\d{3})*(?:\.\d{1,2})?\b|\b\d{1,3}(?:,\d{3})*\.\d{2}\b"#
        let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
        let ignoredPromoHeaders: Set<String> = [
            "SALE", "SPECIAL OFFER", "CLEARANCE", "NEW", "LIMITED TIME", "DEAL", "HOT DEAL", "PRICE"
        ]

        for line in cleanedLines {
            let nsRange = NSRange(line.startIndex..<line.endIndex, in: line)
            let matches = regex?.matches(in: line, options: [], range: nsRange) ?? []

            if matches.isEmpty {
                let upper = line.uppercased()
                let lettersCount = line.unicodeScalars.filter { CharacterSet.letters.contains($0) }.count
                if lettersCount >= 3,
                   !ignoredPromoHeaders.contains(upper),
                   !line.lowercased().hasPrefix("http"),
                   line.count <= 80 {
                    candidateTitles.append(line)
                }
            } else {
                for match in matches {
                    guard let range = Range(match.range, in: line) else { continue }
                    let token = String(line[range])
                    let hasSymbol = token.contains(where: { "$€£₹¥".contains($0) })
                        || token.uppercased().contains("USD")
                        || token.uppercased().contains("INR")
                        || token.uppercased().contains("EUR")
                        || token.uppercased().contains("GBP")

                    let digitsOnly = token
                        .replacingOccurrences(of: ",", with: "")
                        .filter { "0123456789.".contains($0) }

                    if let value = Decimal(string: digitsOnly), value > 0, value < 1_000_000 {
                        detectedPrices.append((value, hasSymbol))
                    }
                }
            }
        }

        let preferredPrice = detectedPrices.first(where: { $0.hasCurrencySymbol })?.amount
            ?? detectedPrices.first?.amount

        let cleanedTitle = candidateTitles.first?
            .replacingOccurrences(of: "Amazon.com:", with: "")
            .replacingOccurrences(of: "Amazon.in:", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return ParsedPriceScan(
            price: preferredPrice,
            suggestedTitle: (cleanedTitle?.isEmpty == true) ? nil : cleanedTitle
        )
    }

    static func parse(rawText: String) -> ParsedPriceScan {
        let lines = rawText.components(separatedBy: .newlines)
        return parse(lines: lines)
    }
}
