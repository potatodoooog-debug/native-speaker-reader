import Foundation
import ImageIO
import Vision

public enum OCRServiceError: Error, LocalizedError {
    case cannotReadImage
    case recognitionFailed

    public var errorDescription: String? {
        switch self {
        case .cannotReadImage:
            "The image could not be read."
        case .recognitionFailed:
            "Text recognition failed."
        }
    }
}

public protocol OCRService: Sendable {
    func recognizeText(from imageURL: URL) async throws -> String
    func recognizeText(from cgImage: CGImage) async throws -> String
}

public struct VisionOCRService: OCRService {
    public init() {}

    public func recognizeText(from imageURL: URL) async throws -> String {
        guard let source = CGImageSourceCreateWithURL(imageURL as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw OCRServiceError.cannotReadImage
        }
        return try await recognizeText(from: image)
    }

    public func recognizeText(from cgImage: CGImage) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                let text = (request.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined(separator: "\n") ?? ""

                continuation.resume(returning: text)
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
