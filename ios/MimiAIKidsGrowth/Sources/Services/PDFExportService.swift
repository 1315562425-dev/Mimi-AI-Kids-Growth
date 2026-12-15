import Foundation
import UIKit

/// 原生 PDF 导出服务：用于 AI 月度/年度报告、人生故事书、十八岁纪念册导出
enum PDFExportService {
    static func exportMarkdownPDF(title: String, subtitle: String, bodyText: String, fileNamePrefix: String) throws -> URL {
        let pageRect = CGRect(x: 0, y: 0, width: 595.2, height: 841.8) // A4
        let margin: CGFloat = 44
        let contentWidth = pageRect.width - margin * 2

        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = margin

            let titleAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 20),
                .foregroundColor: UIColor.label
            ]
            let subAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: UIColor.secondaryLabel
            ]
            let bodyAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12.5),
                .foregroundColor: UIColor.label
            ]

            let titleRect = CGRect(x: margin, y: y, width: contentWidth, height: 60)
            (title as NSString).draw(in: titleRect, withAttributes: titleAttr)
            y += 34

            let subRect = CGRect(x: margin, y: y, width: contentWidth, height: 30)
            (subtitle as NSString).draw(in: subRect, withAttributes: subAttr)
            y += 28

            let paragraphs = bodyText.components(separatedBy: "\n")
            for paragraph in paragraphs {
                let text = paragraph.isEmpty ? " " : paragraph
                let bounding = (text as NSString).boundingRect(
                    with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: bodyAttr,
                    context: nil
                )
                if y + bounding.height + 8 > pageRect.height - margin {
                    ctx.beginPage()
                    y = margin
                }
                (text as NSString).draw(
                    in: CGRect(x: margin, y: y, width: contentWidth, height: bounding.height + 4),
                    withAttributes: bodyAttr
                )
                y += bounding.height + 6
            }
        }

        let cleanPrefix = fileNamePrefix.replacingOccurrences(of: "/", with: "_")
        let url = FileStorageManager.shared.fileURL(
            for: "\(FileStorageManager.Subfolder.exports.rawValue)/\(cleanPrefix)_\(UUID().uuidString.prefix(6)).pdf"
        )
        try data.write(to: url, options: .atomic)
        return url
    }
}
