import ImageIO
import UIKit
import Vision

/// Classifies photos with Vision, on device.
enum FoodClassifier {
    /// Errors shown to the user.
    enum ClassifierError: LocalizedError {
        case unreadableImage
        case unavailableInSimulator

        var errorDescription: String? {
            switch self {
            case .unreadableImage:
                "This photo couldn't be read. Try a different one."
            case .unavailableInSimulator:
                "Photo recognition uses Apple's on-device image classifier, which doesn't run in the iOS Simulator. Run FoodSnap on an iPhone to scan food."
            }
        }
    }

    /// Labels for a photo, most confident first.
    static func labels(for image: UIImage, minimumConfidence: Float = 0.05) async throws -> [FoodLabel] {
        guard let cgImage = image.cgImage else { throw ClassifierError.unreadableImage }
        let observations: [ClassificationObservation]
        do {
            observations = try await ClassifyImageRequest()
                .perform(on: cgImage, orientation: CGImagePropertyOrientation(image.imageOrientation))
        } catch {
            // Vision's classifier doesn't run in the Simulator.
            #if targetEnvironment(simulator)
            throw ClassifierError.unavailableInSimulator
            #else
            throw error
            #endif
        }
        return observations
            .filter { $0.confidence >= minimumConfidence }
            .sorted { $0.confidence > $1.confidence }
            .map { FoodLabel(name: $0.identifier.replacingOccurrences(of: "_", with: " "), confidence: $0.confidence) }
    }
}

/// Converts a UIImage orientation for Vision.
private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
