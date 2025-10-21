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
                    // Scrolling animation: two colors with sliding transition
                    VStack(spacing: 0) {
                        // Top color (new color scrolling down)
                        if let currentColor = state.currentColor {
                            Color(currentColor.uiColor)
                                .frame(height: geometry.size.height * state.scrollProgress)
                        }

                        // Bottom color (old color)
                        if let previousColor = state.previousColor {
                            Color(previousColor.uiColor)
                        }
                    }
                } else {
                    // Non-scrolling: just show current color
                    if let currentColor = state.currentColor {
                        Color(currentColor.uiColor)
                    }
                }
            }
            .opacity(state.alpha)
        }
    }
}
