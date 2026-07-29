import Flutter
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let textRecognitionChannel = FlutterMethodChannel(
      name: "accounting/text_recognition",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    textRecognitionChannel.setMethodCallHandler { call, result in
      guard call.method == "recognizeText" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let data = call.arguments as? FlutterStandardTypedData,
        let image = UIImage(data: data.data)?.cgImage
      else {
        result(FlutterError(code: "bad_image", message: "Could not decode image", details: nil))
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let request = VNRecognizeTextRequest { request, error in
          if let error = error {
            result(FlutterError(code: "vision_error", message: error.localizedDescription, details: nil))
            return
          }
          let text = (request.results as? [VNRecognizedTextObservation])?
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n") ?? ""
          result(text)
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        do {
          try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        } catch {
          result(FlutterError(code: "vision_error", message: error.localizedDescription, details: nil))
        }
      }
    }
  }
}
