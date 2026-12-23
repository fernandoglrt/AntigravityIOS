import UIKit

enum Theme {
    static let bgPrimary = UIColor(red: 11/255, green: 13/255, blue: 18/255, alpha: 1)
    static let bgElevated = UIColor(red: 19/255, green: 23/255, blue: 34/255, alpha: 1)
    static let bgCard = UIColor(red: 22/255, green: 27/255, blue: 40/255, alpha: 1)
    static let bgInput = UIColor(red: 14/255, green: 17/255, blue: 25/255, alpha: 1)
    static let border = UIColor(red: 37/255, green: 46/255, blue: 66/255, alpha: 1)
    static let accent = UIColor(red: 59/255, green: 130/255, blue: 246/255, alpha: 1)
    static let userBubble = UIColor(red: 37/255, green: 99/255, blue: 235/255, alpha: 1)
    static let errorBg = UIColor(red: 58/255, green: 22/255, blue: 30/255, alpha: 1)
    static let errorBorder = UIColor(red: 145/255, green: 45/255, blue: 60/255, alpha: 1)
    static let textPrimary = UIColor(red: 236/255, green: 239/255, blue: 244/255, alpha: 1)
    static let textSecondary = UIColor(red: 142/255, green: 158/255, blue: 184/255, alpha: 1)
    static let danger = UIColor(red: 239/255, green: 68/255, blue: 68/255, alpha: 1)
    static let success = UIColor(red: 34/255, green: 197/255, blue: 94/255, alpha: 1)

    static func formatMarkdown(_ text: String, textColor: UIColor) -> NSAttributedString {
        let baseFont = UIFont.systemFont(ofSize: 15)
        let boldFont = UIFont.boldSystemFont(ofSize: 15)
        let codeFont = UIFont(name: "Menlo-Regular", size: 13) ?? UIFont.systemFont(ofSize: 13)

        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 3

        let result = NSMutableAttributedString(string: text, attributes: [
            .font: baseFont,
            .foregroundColor: textColor,
            .paragraphStyle: paragraph
        ])

        // Format code blocks ```...```
        if let regex = try? NSRegularExpression(pattern: "```(?:[a-zA-Z0-9_+\\-]*)\\n?([\\s\\S]*?)```", options: []) {
            let matches = regex.matches(in: result.string, options: [], range: NSRange(location: 0, length: result.length))
            for match in matches.reversed() {
                if match.numberOfRanges >= 2 {
                    let codeText = (result.string as NSString).substring(with: match.range(at: 1))
                    let styled = NSAttributedString(string: "\n" + codeText.trimmingCharacters(in: .newlines) + "\n", attributes: [
                        .font: codeFont,
                        .foregroundColor: UIColor(red: 165/255, green: 214/255, blue: 255/255, alpha: 1),
                        .backgroundColor: UIColor(red: 9/255, green: 11/255, blue: 16/255, alpha: 1),
                        .paragraphStyle: paragraph
                    ])
                    result.replaceCharacters(in: match.range, with: styled)
                }
            }
        }

        // Format inline code `...`
        if let regex = try? NSRegularExpression(pattern: "`([^`\\n]+)`", options: []) {
            let matches = regex.matches(in: result.string, options: [], range: NSRange(location: 0, length: result.length))
            for match in matches.reversed() {
                if match.numberOfRanges >= 2 {
                    let codeText = (result.string as NSString).substring(with: match.range(at: 1))
                    let styled = NSAttributedString(string: codeText, attributes: [
                        .font: codeFont,
                        .foregroundColor: UIColor(red: 165/255, green: 214/255, blue: 255/255, alpha: 1),
                        .backgroundColor: UIColor(red: 9/255, green: 11/255, blue: 16/255, alpha: 1)
                    ])
                    result.replaceCharacters(in: match.range, with: styled)
                }
            }
        }

        // Format bold **...**
        if let regex = try? NSRegularExpression(pattern: "\\*\\*([^\\*\\n]+)\\*\\*", options: []) {
            let matches = regex.matches(in: result.string, options: [], range: NSRange(location: 0, length: result.length))
            for match in matches.reversed() {
                if match.numberOfRanges >= 2 {
                    let boldText = (result.string as NSString).substring(with: match.range(at: 1))
                    let styled = NSAttributedString(string: boldText, attributes: [
                        .font: boldFont,
                        .foregroundColor: textColor,
                        .paragraphStyle: paragraph
                    ])
                    result.replaceCharacters(in: match.range, with: styled)
                }
            }
        }

        return result
    }

    static func resizeImageForAPI(_ image: UIImage, maxDimension: CGFloat = 1024) -> Data? {
        let size = image.size
        var newSize = size
        if max(size.width, size.height) > maxDimension {
            let ratio = maxDimension / max(size.width, size.height)
            newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        }
        UIGraphicsBeginImageContextWithOptions(newSize, true, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resized = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return resized?.jpegData(compressionQuality: 0.72)
    }
}
