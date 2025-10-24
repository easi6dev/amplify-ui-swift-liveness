//
// Copyright Amazon.com Inc. or its affiliates.
// All Rights Reserved.
//
// SPDX-License-Identifier: Apache-2.0
//

import SwiftUI
@_spi(PredictionsFaceLiveness) import AWSPredictionsPlugin

// Pure SwiftUI Freshness Overlay
struct FreshnessOverlayView: View {
    let state: FreshnessState

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if state.scrollProgress > 0 {
                    VStack(spacing: 0) {
                        if let currentColor = state.currentColor {
                            Color(currentColor.uiColor)
                                .frame(height: geometry.size.height * state.scrollProgress)
                        }

                        if let previousColor = state.previousColor {
                            Color(previousColor.uiColor)
                        }
                    }
                } else {
                    if let currentColor = state.currentColor {
                        Color(currentColor.uiColor)
                    }
                }
            }
            .opacity(state.alpha)
        }
    }
}
