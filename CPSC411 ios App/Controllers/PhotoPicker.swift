import PhotosUI
import UIKit

/// Shows the camera or photo library and hands back the chosen photo, downscaled for storage.
/// Keep a reference to it (e.g. a `lazy var` on the view controller) while it's in use.
final class PhotoPicker: NSObject {
    static var isCameraAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    private weak var presenter: UIViewController?
    private var onPick: ((UIImage) -> Void)?

    init(presenter: UIViewController) {
        self.presenter = presenter
    }

    func chooseFromLibrary(onPick: @escaping (UIImage) -> Void) {
        self.onPick = onPick
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        presenter?.present(picker, animated: true)
    }

    func takePhoto(onPick: @escaping (UIImage) -> Void) {
        guard Self.isCameraAvailable else { return }
        self.onPick = onPick
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = self
        presenter?.present(picker, animated: true)
    }

    /// "Take Photo" (when the device has a camera) and "Choose from Library", for use in a `UIMenu`.
    func menuActions(onPick: @escaping (UIImage) -> Void) -> [UIAction] {
        var actions: [UIAction] = []
        if Self.isCameraAvailable {
            actions.append(UIAction(title: "Take Photo", image: UIImage(systemName: "camera")) { [weak self] _ in
                self?.takePhoto(onPick: onPick)
            })
        }
        actions.append(UIAction(title: "Choose from Library", image: UIImage(systemName: "photo.on.rectangle")) { [weak self] _ in
            self?.chooseFromLibrary(onPick: onPick)
        })
        return actions
    }

    private func deliver(_ image: UIImage) {
        onPick?(image.downscaled(maxDimension: 1600))
        onPick = nil
    }
}

extension PhotoPicker: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else { return }
        // The photo loads on a background queue; hop back to the main actor to deliver it.
        provider.loadObject(ofClass: UIImage.self) { @Sendable object, _ in
            guard let image = object as? UIImage else { return }
            Task { @MainActor in self.deliver(image) }
        }
    }
}

extension PhotoPicker: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        picker.dismiss(animated: true)
        if let image = info[.originalImage] as? UIImage {
            deliver(image)
        }
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}
