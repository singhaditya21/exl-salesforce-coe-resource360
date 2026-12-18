import Foundation

enum SafeURLValidator {
    static let maxURLLength = 2_048
    private static let allowedSchemes: Set<String> = ["https", "http"]

    /// Validates that a stored or imported product URL uses strictly http/https (preventing custom URL scheme or file:// injection).
    static func validatedWebURL(from rawString: String?) -> URL? {
        guard let rawString else { return nil }
        let trimmed = rawString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              trimmed.count <= maxURLLength,
              let components = URLComponents(string: trimmed),
              let scheme = components.scheme?.lowercased(),
              allowedSchemes.contains(scheme),
              let host = components.host,
              !host.isEmpty else {
            return nil
        }
        return components.url
    }

    static func sanitizedWebURLString(from rawString: String?) -> String? {
        validatedWebURL(from: rawString)?.absoluteString
    }
}
