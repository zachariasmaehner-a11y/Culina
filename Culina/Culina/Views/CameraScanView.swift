//
//  CameraScanView.swift
//  Week Peak
//

import SwiftUI
import VisionKit
import Vision
import AVFoundation

struct CameraScanView: View {
    @Binding var recognizedText: String
    @Environment(\.dismiss) private var dismiss

    @State private var errorMessage: String?

    var body: some View {
        Group {
            if let errorMessage = errorMessage {
                VStack(spacing: 16) {
                    Text("Scanner nicht verfügbar")
                        .font(.headline)
                    Text(errorMessage)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                    Button("Schließen") { dismiss() }
                }
                .padding()
            } else {
                _CameraScanRepresentable(recognizedText: $recognizedText, errorMessage: $errorMessage)
            }
        }
        .onAppear {
            preflightChecks()
        }
    }

    private func preflightChecks() {
        #if targetEnvironment(simulator)
        errorMessage = "Der Dokumentenscanner funktioniert nicht im Simulator. Bitte auf einem echten Gerät testen."
        #else
        if !VNDocumentCameraViewController.isSupported {
            errorMessage = "Dieses Gerät unterstützt den Dokumentenscanner nicht."
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if !granted {
                        self.errorMessage = "Kamera-Zugriff wurde verweigert. Bitte erlaube den Zugriff in den Einstellungen."
                    }
                }
            }
        case .denied, .restricted:
            errorMessage = "Kamera-Zugriff verweigert. Bitte in den Einstellungen aktivieren."
        @unknown default:
            break
        }
        #endif
    }
}

// MARK: - UIViewControllerRepresentable

private struct _CameraScanRepresentable: UIViewControllerRepresentable {
    @Binding var recognizedText: String
    @Binding var errorMessage: String?

    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIViewController {
        #if targetEnvironment(simulator)
        // Fallback-VC im Simulator
        return UIHostingController(rootView:
            VStack(spacing: 16) {
                Text("Scanner nicht verfügbar im Simulator.")
                    .font(.headline)
                Button("Schließen") { dismiss() }
            }
            .padding()
        )
        #else
        guard VNDocumentCameraViewController.isSupported else {
            return UIHostingController(rootView:
                VStack(spacing: 16) {
                    Text("Scanner wird auf diesem Gerät nicht unterstützt.")
                        .font(.headline)
                    Button("Schließen") { dismiss() }
                }
                .padding()
            )
        }

        let vc = VNDocumentCameraViewController()
        vc.delegate = context.coordinator
        return vc
        #endif
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let parent: _CameraScanRepresentable

        init(_ parent: _CameraScanRepresentable) {
            self.parent = parent
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            guard scan.pageCount > 0 else {
                parent.dismiss()
                return
            }

            // Nimm die erste Seite
            let image = scan.imageOfPage(at: 0)
            recognizeText(from: image)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.dismiss()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            parent.errorMessage = "Fehler: \(error.localizedDescription)"
            parent.dismiss()
        }

        private func recognizeText(from image: UIImage) {
            guard let cgImage = image.cgImage else {
                DispatchQueue.main.async { self.parent.dismiss() }
                return
            }

            let request = VNRecognizeTextRequest { request, _ in
                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let text = observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")

                DispatchQueue.main.async {
                    self.parent.recognizedText = text
                    self.parent.dismiss()
                }
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["de-DE", "en-US"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                DispatchQueue.main.async {
                    self.parent.errorMessage = "Texterkennung fehlgeschlagen: \(error.localizedDescription)"
                    self.parent.dismiss()
                }
            }
        }
    }
}
