import AVFoundation
import UIKit

/// 视频封面生成与年龄照片对比成长视频合成服务
enum VideoExportService {
    static func generateVideoThumbnail(from videoURL: URL) -> UIImage? {
        let asset = AVURLAsset(url: videoURL)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        let time = CMTime(seconds: 0.5, preferredTimescale: 600)
        if let cgImage = try? generator.copyCGImage(at: time, actualTime: nil) {
            return UIImage(cgImage: cgImage)
        }
        return nil
    }

    static func videoDurationSeconds(from videoURL: URL) -> Double {
        let asset = AVURLAsset(url: videoURL)
        return CMTimeGetSeconds(asset.duration)
    }

    /// 将多张成长照片合成为 MP4 成长变化视频
    static func createSlideshowVideo(
        images: [UIImage],
        secondsPerPhoto: Double = 2.0,
        outputSize: CGSize = CGSize(width: 1080, height: 1440)
    ) async throws -> URL {
        guard !images.isEmpty else {
            throw AppError.validationFailure("请至少选择一张照片")
        }

        let outputURL = FileStorageManager.shared.fileURL(
            for: "\(FileStorageManager.Subfolder.exports.rawValue)/growth_slideshow_\(UUID().uuidString).mp4"
        )
        try? FileManager.default.removeItem(at: outputURL)

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(outputSize.width),
            AVVideoHeightKey: Int(outputSize.height)
        ]
        let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: writerInput,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
                kCVPixelBufferWidthKey as String: Int(outputSize.width),
                kCVPixelBufferHeightKey as String: Int(outputSize.height)
            ]
        )

        guard writer.canAdd(writerInput) else {
            throw AppError.storageFailure("无法初始化视频编码器")
        }
        writer.add(writerInput)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let fps: Int32 = 30
        let framesPerImage = Int(secondsPerPhoto * Double(fps))
        var frameIndex = 0

        for image in images {
            guard let pixelBuffer = makePixelBuffer(from: image, size: outputSize) else { continue }
            for _ in 0..<framesPerImage {
                while !writerInput.isReadyForMoreMediaData {
                    try await Task.sleep(nanoseconds: 10_000_000)
                }
                let time = CMTime(value: CMTimeValue(frameIndex), timescale: fps)
                adaptor.append(pixelBuffer, withPresentationTime: time)
                frameIndex += 1
            }
        }

        writerInput.markAsFinished()
        await withCheckedContinuation { continuation in
            writer.finishWriting {
                continuation.resume()
            }
        }

        if writer.status == .completed {
            return outputURL
        } else {
            throw AppError.storageFailure(writer.error?.localizedDescription ?? "视频合成失败")
        }
    }

    private static func makePixelBuffer(from image: UIImage, size: CGSize) -> CVPixelBuffer? {
        var pixelBuffer: CVPixelBuffer?
        let attrs: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true
        ]
        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            Int(size.width),
            Int(size.height),
            kCVPixelFormatType_32ARGB,
            attrs as CFDictionary,
            &pixelBuffer
        )
        guard status == kCVReturnSuccess, let buffer = pixelBuffer else { return nil }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: Int(size.width),
            height: Int(size.height),
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
        ) else { return nil }

        context.setFillColor(UIColor.black.cgColor)
        context.fill(CGRect(origin: .zero, size: size))

        if let cgImage = image.cgImage {
            let imgSize = CGSize(width: cgImage.width, height: cgImage.height)
            let scale = min(size.width / imgSize.width, size.height / imgSize.height)
            let drawW = imgSize.width * scale
            let drawH = imgSize.height * scale
            let drawRect = CGRect(
                x: (size.width - drawW) / 2,
                y: (size.height - drawH) / 2,
                width: drawW,
                height: drawH
            )
            context.draw(cgImage, in: drawRect)
        }
        return buffer
    }
}
