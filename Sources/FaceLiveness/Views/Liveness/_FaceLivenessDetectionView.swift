//
// Copyright Amazon.com Inc. or its affiliates.
// All Rights Reserved.
//
// SPDX-License-Identifier: Apache-2.0
//

import SwiftUI

struct _FaceLivenessDetectionView<VideoView, InstructionView>: View where VideoView: View, InstructionView: View {
    let videoView: VideoView
    let instructionView: (InstructionStatus) -> InstructionView
    @ObservedObject var viewModel: FaceLivenessDetectionViewModel
    @Binding var displayResultsView: Bool

    init(
        viewModel: FaceLivenessDetectionViewModel,
        @ViewBuilder instructionView: @escaping (InstructionStatus) -> InstructionView,
        @ViewBuilder videoView: @escaping () -> VideoView
    ) {
        self.viewModel = viewModel
        self.instructionView = instructionView
        self.videoView = videoView()

        self._displayResultsView = .init(
            get: { viewModel.livenessState.state == .completed },
            set: { _ in }
        )
    }

    var body: some View {
        ZStack {
            VStack(spacing: 48) {
                videoView
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 100)
                    .padding(.horizontal, 50)
                
                Spacer()
            }
            
            if let freshnessState = viewModel.freshnessState {
                FreshnessOverlayView(state: freshnessState)
                    .ignoresSafeArea()
            }
            
            VStack(spacing: 48) {
                Spacer()
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 100)
                    .padding(.horizontal, 50)
                
                InstructionContainerView(
                    viewModel: viewModel,
                    instructionView: instructionView
                )
                .padding(.horizontal, 24)
                
                Spacer()
            }
            .allowsHitTesting(false)
        }
    }
}
