//
// Copyright Amazon.com Inc. or its affiliates.
// All Rights Reserved.
//
// SPDX-License-Identifier: Apache-2.0
//

import AVFoundation
import CoreImage
import UIKit

final class VideoChunker {
    var state = State.pending
    let assetWriter: AVAssetWriter
    let assetWriterDelegate: AssetWriterDelegate
    let assetWriterInput: AVAssetWriterInput
    let pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor
    var startTimeSeconds: Double?
    var provideSingleFrame: ((UIImage) -> Void)?

    init(
        assetWriter: AVAssetWriter,
        assetWriterDelegate: AssetWriterDelegate,
        assetWriterInput: AVAssetWriterInput
    ) {
        self.assetWriter = assetWriter
        self.assetWriterDelegate = assetWriterDelegate
        self.assetWriterInput = assetWriterInput
        self.pixelBufferAdaptor = .init(assetWriterInput: assetWriterInput)
        self.assetWriterInput.expectsMediaDataInRealTime = true
        self.assetWriter.delegate = assetWriterDelegate
        self.assetWriter.add(assetWriterInput)
    }

    func start() {
        guard state == .pending else { return }
        assetWriter.startWriting()
        // Don't start session here - will start on first frame
        state = .writing
    }

    func finish(singleFrame: @escaping (UIImage) -> Void) {
        self.provideSingleFrame = singleFrame
        state = .awaitingSingleFrame

        // explicitly calling `endSession` is unnecessary
        if assetWriter.status != .completed {
            assetWriter.finishWriting {}
        }
    }

    func consume(_ buffer: CMSampleBuffer) {
        if state == .awaitingSingleFrame {
            guard let imageBuffer = buffer.imageBuffer else { return }
            let singleFrame = singleFrame(from: imageBuffer)
            provideSingleFrame?(singleFrame)
            state = .complete
        }

        guard state == .writing else { return }

        if assetWriterInput.isReadyForMoreMediaData {
            let timestamp = CMSampleBufferGetPresentationTimeStamp(buffer).seconds

            // Start session on first frame
            if startTimeSeconds == nil {
                startTimeSeconds = timestamp
                assetWriter.startSession(atSourceTime: CMSampleBufferGetPresentationTimeStamp(buffer))
            }

            guard let startTimeSeconds else {
                return
            }
            let presentationTime = CMTime(seconds: timestamp - startTimeSeconds, preferredTimescale: 600)
            guard let imageBuffer = buffer.imageBuffer else { return }

            // Crop and resize to 480x640 for server
            let processedBuffer = cropAndResizeTo480x640(pixelBuffer: imageBuffer)

            pixelBufferAdaptor.append(
                processedBuffer,
                withPresentationTime: presentationTime
            )
        }
    }

    private func cropAndResizeTo480x640(pixelBuffer: CVPixelBuffer) -> CVPixelBuffer {
        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)

        let targetWidth = 480
        let targetHeight = 640

        // If already correct size, return as-is
        if width == targetWidth && height == targetHeight {
            return pixelBuffer
        }
        
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        var processedImage = ciImage

        // Calculate center crop to 3:4 ratio (480:640)
        let sourceAspect = Double(width) / Double(height)
        let targetAspect = Double(targetWidth) / Double(targetHeight)  // 0.75 (3:4)

        var cropRect: CGRect

        if sourceAspect > targetAspect {
            // Source is wider - crop horizontally (left/right)
            let cropWidth = height * targetWidth / targetHeight
            let xOffset = (width - Int(cropWidth)) / 2
            cropRect = CGRect(x: xOffset, y: 0, width: Int(cropWidth), height: height)
        } else {
            // Source is taller - crop vertically (top/bottom)
            let cropHeight = width * targetHeight / targetWidth
            let yOffset = (height - Int(cropHeight)) / 2
            cropRect = CGRect(x: 0, y: yOffset, width: width, height: Int(cropHeight))
        }

        // Crop to center 3:4 region
        processedImage = ciImage.cropped(to: cropRect)

        // Translate to origin
        processedImage = processedImage.transformed(
            by: CGAffineTransform(translationX: -cropRect.origin.x, y: -cropRect.origin.y)
        )

        // Scale to 480x640
        let scaleX = CGFloat(targetWidth) / cropRect.width
        let scaleY = CGFloat(targetHeight) / cropRect.height
        processedImage = processedImage.transformed(
            by: CGAffineTransform(scaleX: scaleX, y: scaleY)
        )

        // Create output buffer
        var outputBuffer: CVPixelBuffer?
        let attributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: targetWidth,
            kCVPixelBufferHeightKey as String: targetHeight,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:]
        ]

        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            targetWidth,
            targetHeight,
            kCVPixelFormatType_32BGRA,
            attributes as CFDictionary,
            &outputBuffer
        )

        guard status == kCVReturnSuccess, let output = outputBuffer else {
            print("⚠️ Failed to create output buffer, returning original")
            return pixelBuffer
        }

        // Render
        let context = CIContext()
        context.render(processedImage, to: output)

        return output
    }

    private func singleFrame(from buffer: CVPixelBuffer) -> UIImage {
        let ciImage = CIImage(cvPixelBuffer: buffer)
        let uiImage = UIImage(ciImage: ciImage)
        return uiImage
    }
}
