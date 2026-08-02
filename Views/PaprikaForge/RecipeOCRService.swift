import UIKit
import Vision

enum RecipeOCRError: LocalizedError {
    case imageConversionFailed
    case recognitionFailed

    var errorDescription: String? {
        switch self {
        case .imageConversionFailed:
            return "PaprikaForge could not prepare the scanned image for OCR."
        case .recognitionFailed:
            return "PaprikaForge could not recognize text in the scanned image."
        }
    }
}

struct RecipeOCRService {
    static func recognizeText(in images: [UIImage]) async throws -> String {
        var recognizedPages: [String] = []

        for (index, image) in images.enumerated() {
            let pageText = try await recognizeText(in: image)

            let labeledPage = """
            PAGE \(index + 1)

            \(pageText)
            """

            recognizedPages.append(labeledPage)
        }

        return recognizedPages.joined(separator: "\n\n--------------------\n\n")
    }

    private static func recognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw RecipeOCRError.imageConversionFailed
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let observations =
                        request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(
                        throwing: RecipeOCRError.recognitionFailed
                    )
                    return
                }

                let lines = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }

                continuation.resume(returning: lines.joined(separator: "\n"))
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US"]

            let handler = VNImageRequestHandler(
                cgImage: cgImage,
                orientation: image.cgImageOrientation,
                options: [:]
            )

            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}

private extension UIImage {
    var cgImageOrientation: CGImagePropertyOrientation {
        switch imageOrientation {
        case .up:
            return .up
        case .upMirrored:
            return .upMirrored
        case .down:
            return .down
        case .downMirrored:
            return .downMirrored
        case .left:
            return .left
        case .leftMirrored:
            return .leftMirrored
        case .right:
            return .right
        case .rightMirrored:
            return .rightMirrored
        @unknown default:
            return .up
        }
    }
}
