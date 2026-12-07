import PhotosUI
import SwiftUI

enum PhotoSource {
    /// False in some Simulators and on devices without a camera.
    static var isCameraAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }
}

extension View {
    /// Attaches the photo library picker and the camera to a view. Set either binding to true to show it;
    /// the chosen photo arrives in `onPick`, downscaled to at most 1,600 px for storage.
    func photoSource(showLibrary: Binding<Bool>, showCamera: Binding<Bool>,
                     onPick: @escaping (UIImage) -> Void) -> some View {
        modifier(PhotoSourceModifier(showLibrary: showLibrary, showCamera: showCamera, onPick: onPick))
    }
}

private struct PhotoSourceModifier: ViewModifier {
    @Binding var showLibrary: Bool
    @Binding var showCamera: Bool
    let onPick: (UIImage) -> Void
    @State private var libraryItem: PhotosPickerItem?

    func body(content: Content) -> some View {
        content
            .photosPicker(isPresented: $showLibrary, selection: $libraryItem, matching: .images)
            .onChange(of: libraryItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        onPick(image.downscaled(maxDimension: 1600))
                    }
                    libraryItem = nil
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { image in onPick(image.downscaled(maxDimension: 1600)) }
                    .ignoresSafeArea()
            }
    }
}

/// SwiftUI has no camera view, so this wraps UIKit's `UIImagePickerController`.
private struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker

        init(parent: CameraPicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onPick(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
