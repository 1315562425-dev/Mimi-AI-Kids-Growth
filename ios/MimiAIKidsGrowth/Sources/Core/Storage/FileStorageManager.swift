import Foundation
import UIKit

/// 本地文件系统管理器：原件保留、可选 AES-GCM 加密存储、缩略图生成与彻底删除清理
final class FileStorageManager {
    static let shared = FileStorageManager()

    enum Subfolder: String, CaseIterable {
        case avatars = "Avatars"
        case photos = "Photos"
        case videos = "Videos"
        case voices = "Voices"
        case artworks = "Artworks"
        case thumbnails = "Thumbnails"
        case exports = "Exports"
        case backups = "Backups"
    }

    private let fileManager = FileManager.default
    let rootURL: URL

    init(rootURL: URL? = nil) {
        if let rootURL {
            self.rootURL = rootURL
        } else {
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? fileManager.temporaryDirectory
            self.rootURL = appSupport.appendingPathComponent("MimiAIKidsGrowth", isDirectory: true)
        }
        ensureDirectoriesExist()
    }

    func ensureDirectoriesExist() {
        for folder in Subfolder.allCases {
            let dir = rootURL.appendingPathComponent(folder.rawValue, isDirectory: true)
            if !fileManager.fileExists(atPath: dir.path) {
                try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
            }
        }
    }

    func saveData(_ data: Data, subfolder: Subfolder, fileName: String, encrypt: Bool = false) throws -> String {
        ensureDirectoriesExist()
        let relativePath = "\(subfolder.rawValue)/\(fileName)"
        let targetURL = rootURL.appendingPathComponent(relativePath)
        let payload = encrypt ? try CryptoService.shared.encrypt(data) : data
        do {
            try payload.write(to: targetURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return relativePath
        } catch {
            throw AppError.storageFailure("写入文件失败：\(error.localizedDescription)")
        }
    }

    func loadData(relativePath: String, encrypted: Bool = false) throws -> Data {
        let url = rootURL.appendingPathComponent(relativePath)
        guard fileManager.fileExists(atPath: url.path) else {
            throw AppError.storageFailure("文件不存在：\(relativePath)")
        }
        let raw = try Data(contentsOf: url)
        return encrypted ? try CryptoService.shared.decrypt(raw) : raw
    }

    func saveImage(_ image: UIImage, subfolder: Subfolder, baseName: String = UUID().uuidString, encrypt: Bool = false) throws -> (originalPath: String, thumbnailPath: String?) {
        guard let jpegData = image.jpegData(compressionQuality: 0.92) else {
            throw AppError.storageFailure("图片编码失败")
        }
        let fileName = "\(baseName).jpg"
        let originalPath = try saveData(jpegData, subfolder: subfolder, fileName: fileName, encrypt: encrypt)

        var thumbnailPath: String?
        if let thumb = generateThumbnail(from: image, maxDimension: 360),
           let thumbData = thumb.jpegData(compressionQuality: 0.78) {
            thumbnailPath = try? saveData(thumbData, subfolder: .thumbnails, fileName: "thumb_\(baseName).jpg", encrypt: encrypt)
        }
        return (originalPath, thumbnailPath)
    }

    func loadImage(relativePath: String?, encrypted: Bool = false) -> UIImage? {
        guard let relativePath, !relativePath.isEmpty else { return nil }
        guard let data = try? loadData(relativePath: relativePath, encrypted: encrypted) else { return nil }
        return UIImage(data: data)
    }

    func copyFile(from sourceURL: URL, subfolder: Subfolder, fileName: String, encrypt: Bool = false) throws -> String {
        let data = try Data(contentsOf: sourceURL)
        return try saveData(data, subfolder: subfolder, fileName: fileName, encrypt: encrypt)
    }

    func fileURL(for relativePath: String) -> URL {
        rootURL.appendingPathComponent(relativePath)
    }

    func deleteFile(relativePath: String?) {
        guard let relativePath, !relativePath.isEmpty else { return }
        let url = rootURL.appendingPathComponent(relativePath)
        if fileManager.fileExists(atPath: url.path) {
            try? fileManager.removeItem(at: url)
        }
    }

    func fileSize(relativePath: String) -> Int64 {
        let url = rootURL.appendingPathComponent(relativePath)
        let attrs = try? fileManager.attributesOfItem(atPath: url.path)
        return (attrs?[.size] as? NSNumber)?.int64Value ?? 0
    }

    private func generateThumbnail(from image: UIImage, maxDimension: CGFloat) -> UIImage? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(maxDimension / size.width, maxDimension / size.height, 1.0)
        let targetSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
}
