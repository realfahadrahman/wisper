import Foundation

public enum WritingMode: String, CaseIterable, Codable, Identifiable {
    case natural = "Natural"
    case email = "Email"
    case casual = "Casual"
    case clean = "Clean"

    public var id: String { rawValue }
    public var detail: String {
        switch self {
        case .natural: "Clear, natural wording for prompts and notes"
        case .email: "A polished email, with a greeting and sign-off when appropriate"
        case .casual: "Relaxed wording for texts and chat"
        case .clean: "Light cleanup while keeping your original phrasing"
        }
    }
}

public struct VocabularyCorrection: Codable, Hashable, Identifiable {
    public var id: UUID
    public var heard: String
    public var preferred: String

    public init(id: UUID = UUID(), heard: String, preferred: String) {
        self.id = id
        self.heard = heard.trimmingCharacters(in: .whitespacesAndNewlines)
        self.preferred = preferred.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

public enum DictationFormatter {
    private static let fillers = #"\b(um+|uh+|erm|you know|sort of|kind of)\b[,.]?\s*"#

    public static func format(_ transcript: String, mode: WritingMode, corrections: [VocabularyCorrection]) -> String {
        var text = transcript
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        for correction in corrections.sorted(by: { $0.heard.count > $1.heard.count }) where !correction.heard.isEmpty {
            let pattern = "(?i)\\b" + NSRegularExpression.escapedPattern(for: correction.heard) + "\\b"
            text = text.replacingOccurrences(of: pattern, with: NSRegularExpression.escapedTemplate(for: correction.preferred), options: .regularExpression)
        }

        if mode != .clean {
            text = text.replacingOccurrences(of: fillers, with: "", options: [.regularExpression, .caseInsensitive])
        }
        text = text.replacingOccurrences(of: #"\s+([,.;:!?])"#, with: "$1", options: .regularExpression)
        text = text.replacingOccurrences(of: #"([.!?])(?=[A-Za-z])"#, with: "$1 ", options: .regularExpression)
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return "" }
        text = text.prefix(1).uppercased() + text.dropFirst()
        if let last = text.last, !".!?".contains(last) { text.append(".") }

        switch mode {
        case .natural, .clean: return text
        case .casual:
            return text
                .replacingOccurrences(of: #"\bI am\b"#, with: "I'm", options: .regularExpression)
                .replacingOccurrences(of: #"\bdo not\b"#, with: "don't", options: .regularExpression)
        case .email:
            return emailize(text)
        }
    }

    private static func emailize(_ text: String) -> String {
        let lowered = text.lowercased()
        if lowered.hasPrefix("hi ") || lowered.hasPrefix("hello ") || lowered.hasPrefix("dear ") || lowered.contains("\n") {
            return text
        }
        return "Hello,\n\n\(text)\n\nBest,"
    }
}
