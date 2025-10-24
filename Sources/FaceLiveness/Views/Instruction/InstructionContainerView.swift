//
// Copyright Amazon.com Inc. or its affiliates.
// All Rights Reserved.
//
// SPDX-License-Identifier: Apache-2.0
//

import SwiftUI
import Combine
@_spi(PredictionsFaceLiveness) import AWSPredictionsPlugin

public enum InstructionStatus {
    case faceNotDetected
    case multipleFacesDetected
    case moveFaceBack
    case moveFaceCloser
    case moveToDimmerArea
    case moveToBrighterArea
    case holdStill
    case verifying
}

struct InstructionContainerView<InstructionView: View>: View {
    @ObservedObject var viewModel: FaceLivenessDetectionViewModel

    let instructionView: (InstructionStatus) -> InstructionView

    var body: some View {
        switch viewModel.livenessState.state {
        case .displayingFreshness:
            instructionView(.holdStill)

        case let .awaitingFaceInOvalMatch(reason, _):
            instructionView(for: reason)

        case .recording(ovalDisplayed: true):
            instructionView(.moveFaceCloser)
                .onAppear {
                    UIAccessibility.post(
                        notification: .announcement,
                        argument: LocalizedStrings.challenge_instruction_move_face_closer
                    )
                }
        case .pendingFacePreparedConfirmation(let reason):
            instructionView(for: reason)
        case .completedDisplayingFreshness:
            instructionView(.verifying)
        case .completedNoLightCheck:
            instructionView(.verifying)
        case .faceMatched:
            if let challenge = viewModel.challengeReceived,
               case .faceMovementAndLightChallenge = challenge {
                instructionView(.holdStill)
            } else {
                EmptyView()
            }
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private func instructionView(for reason: LivenessStateMachine.FaceNotPreparedReason) -> some View {
        switch reason {
        case .faceTooClose:
            instructionView(.moveFaceBack)
        case .moveFaceCloser:
            instructionView(.moveFaceCloser)
        case .moveToDimmerArea:
            instructionView(.moveToDimmerArea)
        case .moveToBrighterArea:
            instructionView(.moveToBrighterArea)
        case .multipleFaces:
            instructionView(.multipleFacesDetected)
        case .noFace, .notInOval, .moveFaceRight, .moveFaceLeft:
            instructionView(.faceNotDetected)
        case .pendingCheck:
            EmptyView()
        }
    }
}
