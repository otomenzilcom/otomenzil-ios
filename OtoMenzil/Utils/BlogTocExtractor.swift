import Foundation

struct BlogTocItem: Identifiable, Hashable {
    let id: String
    let level: Int
    let text: String
}

enum BlogTocExtractor {
    static func extract(from content: String) -> [BlogTocItem] {
        if isHtmlContent(content) {
            return extractFromHtml(content)
        }
        return extractFromMarkdown(content)
    }

    private static func isHtmlContent(_ content: String) -> Bool {
        content.range(of: #"<(?:p|h[1-6]|table|figure|div|ul|ol|blockquote)\b"#, options: .regularExpression) != nil
    }

    private static func extractFromMarkdown(_ content: String) -> [BlogTocItem] {
        var items: [BlogTocItem] = []
        var usedIds = Set<String>()

        for line in content.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let level: Int?
            let text: String

            if trimmed.hasPrefix("#### ") {
                level = 4
                text = String(trimmed.dropFirst(5)).trimmingCharacters(in: .whitespaces)
            } else if trimmed.hasPrefix("### ") {
                level = 3
                text = String(trimmed.dropFirst(4)).trimmingCharacters(in: .whitespaces)
            } else if trimmed.hasPrefix("## ") {
                level = 2
                text = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
            } else if trimmed.hasPrefix("# ") {
                level = 1
                text = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespaces)
            } else {
                level = nil
                text = ""
            }

            if let level, !text.isEmpty {
                let id = uniqueHeadingId(for: text, used: &usedIds)
                items.append(BlogTocItem(id: id, level: level, text: text))
            }
        }

        return items
    }

    private static func extractFromHtml(_ html: String) -> [BlogTocItem] {
        var items: [BlogTocItem] = []
        var usedIds = Set<String>()
        let pattern = #"<h([1-4])(?:\s[^>]*)?>([\s\S]*?)<\/h\1>"#

        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return []
        }

        let range = NSRange(html.startIndex ..< html.endIndex, in: html)
        regex.enumerateMatches(in: html, options: [], range: range) { match, _, _ in
            guard
                let match,
                match.numberOfRanges >= 3,
                let levelRange = Range(match.range(at: 1), in: html),
                let innerRange = Range(match.range(at: 2), in: html),
                let level = Int(html[levelRange])
            else { return }

            let raw = String(html[innerRange])
            let text = raw
                .replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
                .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard !text.isEmpty else { return }
            let id = uniqueHeadingId(for: text, used: &usedIds)
            items.append(BlogTocItem(id: id, level: level, text: text))
        }

        return items
    }

    private static func uniqueHeadingId(for text: String, used: inout Set<String>) -> String {
        let base = text
            .lowercased()
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "tr_TR"))
            .replacingOccurrences(of: #"[^a-z0-9\s-]"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))

        var candidate = base.isEmpty ? "baslik" : base
        var index = 2
        while used.contains(candidate) {
            candidate = "\(base)-\(index)"
            index += 1
        }
        used.insert(candidate)
        return candidate
    }

    /// Inject stable heading ids for TOC anchors (matches web `addHeadingIdsToHtml`).
    static func injectHeadingIds(into html: String, items: [BlogTocItem]) -> String {
        guard !items.isEmpty else { return html }

        var index = 0
        let pattern = #"<h([1-4])(\s[^>]*)?>"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return html
        }

        let nsHtml = html as NSString
        let matches = regex.matches(in: html, options: [], range: NSRange(location: 0, length: nsHtml.length))
        guard !matches.isEmpty else { return html }

        var result = html
        var itemIndex = items.count - 1

        for match in matches.reversed() {
            guard itemIndex >= 0 else { break }
            let item = items[itemIndex]

            guard match.numberOfRanges >= 3,
                  let tagRange = Range(match.range, in: html),
                  let levelRange = Range(match.range(at: 1), in: html),
                  let attrsRange = Range(match.range(at: 2), in: html)
            else {
                itemIndex -= 1
                continue
            }

            let level = String(html[levelRange])
            var attrs = String(html[attrsRange])
            if attrs.contains("id=") {
                itemIndex -= 1
                continue
            }

            attrs = attrs.replacingOccurrences(
                of: #"\sid=(["'])[^"']*\1"#,
                with: "",
                options: .regularExpression
            )

            let replacement = "<h\(level)\(attrs) id=\"\(item.id)\">"
            if let replaceRange = Range(match.range, in: result) {
                result.replaceSubrange(replaceRange, with: replacement)
            }

            itemIndex -= 1
        }

        return result
    }
}
