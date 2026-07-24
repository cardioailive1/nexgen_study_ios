import Foundation
import PDFKit

/// Pulls plain text out of an imported file for a form field.
enum DocumentTextExtractor {
    // ponytail: PDF + plain text only. DOCX/DOC reading needs an unzip+inflate
    // that iOS ships no API for; the paste-into-textarea path already covers
    // those. Upgrade: a DEFLATE reader over the Compression framework.

    private static let plainExtensions: Set<String> = ["txt", "md", "markdown", "csv", "json", "rtf", "text"]

    static func text(from url: URL) -> String? {
        let ext = url.pathExtension.lowercased()
        if ext == "pdf" {
            guard let document = PDFDocument(url: url) else { return nil }
            let pages = (0..<document.pageCount).compactMap { document.page(at: $0)?.string }
            let joined = pages.joined(separator: "\n")
            return joined.isEmpty ? nil : joined
        }
        if plainExtensions.contains(ext) {
            return try? String(contentsOf: url, encoding: .utf8)
        }
        return nil
    }
}
