//
// Copyright Amazon.com Inc. or its affiliates.
// All Rights Reserved.
//
// SPDX-License-Identifier: Apache-2.0
//

import UIKit
import AVFoundation
import Vision
import Amplify
@_spi(PredictionsFaceLiveness) import AWSPredictionsPlugin

final class _LivenessViewController: UIViewController {
    let viewModel: FaceLivenessDetectionViewModel
    var previewLayer: CALayer?
    var circularMaskLayer: CAShapeLayer?

    let faceShapeLayer = CAShapeLayer()
    var ovalExists = false
    var ovalRect: CGRect?
    var freshness = Freshness()
    var readyForOval = false
    // ovalView removed - using circular camera mask instead

    init(
        viewModel: FaceLivenessDetectionViewModel
    ) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
        viewModel.livenessViewControllerDelegate = self


        viewModel.normalizeFace = { [weak self] face in
            guard let self = self else { return face }
            return DispatchQueue.main.sync {
                // Face detection runs on full captured frame, but we need to normalize
                // to the center 3:4 crop that will be sent to server (480x640)
                // For now, use UI dimensions as proxy
                let width = self.view.frame.width
                let height = width / 3 * 4
                return face.normalize(width: width, height: height)
            }
        }
    }
    
    deinit {
        guard let previewLayer = self.previewLayer else { return }
        previewLayer.removeFromSuperlayer()
        (previewLayer as? AVCaptureVideoPreviewLayer)?.session = nil
        self.previewLayer = nil
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        setupAVLayer()
    }

    private var previewLayerRect: CGRect {
        let x = view.frame.minX
        let y = view.frame.minY
        let width = view.frame.width
        let height = width
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    private func circularMaskPath(for rect: CGRect) -> CGPath {
        UIBezierPath(
            arcCenter: CGPoint(x: rect.width / 2, y: rect.height / 2),
            radius: rect.width / 2,
            startAngle: 0,
            endAngle: .pi * 2,
            clockwise: true
        ).cgPath
    }
    
    override func viewDidLayoutSubviews() {
        let previewLayerRect = previewLayerRect
        previewLayer?.frame = previewLayerRect
        previewLayer?.position = view.center
        circularMaskLayer?.path = circularMaskPath(for: previewLayerRect)
        viewModel.cameraViewRect = previewLayerRect
    }

    private func setupAVLayer() {
        guard previewLayer == nil else { return }

        let previewLayerRect = previewLayerRect
        guard let avLayer = viewModel.configureCamera(withinFrame: previewLayerRect) else {
            DispatchQueue.main.async {
                self.viewModel.livenessState
                    .unrecoverableStateEncountered(.missingVideoPermission)
            }
            return
        }

        avLayer.position = view.center
        self.previewLayer = avLayer
        if let previewLayer = self.previewLayer {
            viewModel.cameraViewRect = previewLayer.frame
        }

        // Add circular mask to the camera preview
        let maskLayer = CAShapeLayer()
        self.circularMaskLayer = maskLayer
        maskLayer.path = circularMaskPath(for: previewLayerRect)
        avLayer.mask = maskLayer

        DispatchQueue.main.async {
            self.view.layer.insertSublayer(avLayer, at: 0)
            self.view.layoutIfNeeded()

            self.viewModel.startSession()
        }
    }
    
    var runningFreshness = false
    var hasSentClientInformationEvent = false
    var challengeID = UUID().uuidString
    var initialFace: FaceDetection?
    var videoStartTimeStamp: UInt64?
    var faceMatchStartTime: UInt64?
    var freshnessEventsComplete = false
    var videoSentCount = 0
    var hasSentFinalEvent = false
    var hasSentEmptyFinalVideoEvent = false


    required init?(coder: NSCoder) { fatalError() }
}

extension _LivenessViewController: FaceLivenessViewControllerPresenter {
    func displaySingleFrame(uiImage: UIImage) {
        DispatchQueue.main.async {
            guard let previewLayer = self.previewLayer else { return }
            let imageView = UIImageView(image: uiImage)
            imageView.contentMode = .scaleAspectFill
            imageView.frame = previewLayer.frame
            imageView.layer.cornerRadius = self.previewLayerRect.width / 2
            imageView.layer.masksToBounds = true
            self.view.addSubview(imageView)
            (previewLayer as? AVCaptureVideoPreviewLayer)?.session = nil
            previewLayer.removeFromSuperlayer()
            self.viewModel.stopRecording()
        }
    }

    func displayFreshness(colorSequences: [FaceLivenessSession.DisplayColor]) {
        DispatchQueue.main.async {
            self.viewModel.livenessState.displayingFreshness()
        }

        // Get screen bounds for full screen coverage
        let screenBounds = UIScreen.main.bounds

        self.freshness.showColorSequences(
            colorSequences,
            width: screenBounds.width,
            height: screenBounds.height,
            onStateUpdate: { [weak self] state in
                DispatchQueue.main.async {
                    self?.viewModel.freshnessState = state
                }
            },
            onNewColor: { [weak self] colorEvent in
                self?.viewModel.sendColorDisplayedEvent(colorEvent)
            },
            onComplete: { [weak self] in
                guard let self else { return }
                DispatchQueue.main.async {
                    self.viewModel.freshnessState = nil
                }
                self.viewModel.handleFreshnessComplete()
            }
        )
    }

    func drawOvalInCanvas(_ ovalRect: CGRect) {
        // Oval guide is hidden - user relies on circular camera mask instead
        self.ovalRect = ovalRect
        self.ovalExists = true
    }
    
    func completeNoLightCheck() {
        self.viewModel.completeNoLightCheck()
    }
}
