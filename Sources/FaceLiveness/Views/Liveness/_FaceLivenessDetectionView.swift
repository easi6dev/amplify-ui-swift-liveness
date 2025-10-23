//
// Copyright Amazon.com Inc. or its affiliates.
// All Rights Reserved.
//
// SPDX-License-Identifier: Apache-2.0
//

import SwiftUI

struct _FaceLivenessDetectionView<VideoView: View>: View {
    let videoView: VideoView
    @ObservedObject var viewModel: FaceLivenessDetectionViewModel
    @Binding var displayResultsView: Bool

    init(
        viewModel: FaceLivenessDetectionViewModel,
        @ViewBuilder videoView: @escaping () -> VideoView
    ) {
        self.viewModel = viewModel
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
                    .padding(.top, 96)
                    .padding(.horizontal, 48)

                // Instruction text below camera
                InstructionContainerView(
                    viewModel: viewModel
                )

                Spacer()
            }

            // Freshness overlay covering entire screen - Pure SwiftUI
            if let freshnessState = viewModel.freshnessState {
                FreshnessOverlayView(state: freshnessState)
                    .ignoresSafeArea()
            }
        }
    }
}
