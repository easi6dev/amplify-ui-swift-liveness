//
// Copyright Amazon.com Inc. or its affiliates.
// All Rights Reserved.
//
// SPDX-License-Identifier: Apache-2.0
//

import UIKit
import Amplify
@_spi(PredictionsFaceLiveness) import AWSPredictionsPlugin

// Import FreshnessState from ViewModel
typealias ColorSequence = FaceLivenessSession.DisplayColor

class Freshness {
    var colorSequences: [FaceLivenessSession.DisplayColor] = []
    let tickRate: Double
    let initialAlpha: CGFloat
    let secondaryAlpha: CGFloat
    var timer: Timer? = nil

    init(
        tickRate: Double = 0.01,
        initialAlpha: CGFloat = 0.9,
        secondaryAlpha: CGFloat = 0.75
    ) {
        self.tickRate = tickRate
        self.initialAlpha = initialAlpha
        self.secondaryAlpha = secondaryAlpha
    }

    struct ColorEvent {
        let currentColor: FaceLivenessSession.DisplayColor
        let previousColor: FaceLivenessSession.DisplayColor
        let sequenceNumber: Int
        let colorStartTime: UInt64
    }

    func showColorSequences(
        _ colorSequences: [FaceLivenessSession.DisplayColor],
        width: CGFloat,
        height: CGFloat,
        onStateUpdate: @escaping (FreshnessState) -> Void,
        onNewColor: @escaping (ColorEvent) -> Void,
        onComplete: @escaping () -> Void
    ) {
        self.colorSequences = colorSequences
        _showColorSequences(
            colorIndex: 0,
            previousColor: nil,
            height: height,
            onStateUpdate: onStateUpdate,
            onNewColor: onNewColor,
            onComplete: onComplete
        )
    }


    private func _showColorSequences(
        colorIndex: Int,
        previousColor: FaceLivenessSession.DisplayColor?,
        height: CGFloat,
        onStateUpdate: @escaping (FreshnessState) -> Void,
        onNewColor: @escaping (ColorEvent) -> Void,
        onComplete: @escaping () -> Void
    ) {
        if colorIndex >= colorSequences.count {
            onStateUpdate(FreshnessState(currentColor: nil, previousColor: nil, alpha: 0, scrollProgress: 0))
            onComplete()
            return
        }

        let currentFreshnessColor = colorSequences[colorIndex]

        if !currentFreshnessColor.shouldScroll {
            // Non-scrolling color: just show it
            onStateUpdate(FreshnessState(
                currentColor: currentFreshnessColor,
                previousColor: previousColor,
                alpha: initialAlpha,
                scrollProgress: 0
            ))

            let previous = previousColor ?? currentFreshnessColor
            onNewColor(
                .init(
                    currentColor: currentFreshnessColor,
                    previousColor: previous,
                    sequenceNumber: colorIndex,
                    colorStartTime: Date().timestampMilliseconds
                )
            )

            DispatchQueue.main.asyncAfter(
                deadline: .now() + Double(currentFreshnessColor.duration / 1_000)
            ) {
                if colorIndex < self.colorSequences.count - 1 {
                    onNewColor(
                        .init(
                            currentColor: self.colorSequences[colorIndex + 1],
                            previousColor: currentFreshnessColor,
                            sequenceNumber: colorIndex + 1,
                            colorStartTime: Date().timestampMilliseconds
                        )
                    )
                }
                self._showColorSequences(
                    colorIndex: colorIndex + 1,
                    previousColor: currentFreshnessColor,
                    height: height,
                    onStateUpdate: onStateUpdate,
                    onNewColor: onNewColor,
                    onComplete: onComplete
                )
            }
        } else {
            // Scrolling color: animate scroll progress
            var msElapsed: Double = 0
            let totalDuration = Double(currentFreshnessColor.duration / 1_000)

            Timer.scheduledTimer(withTimeInterval: tickRate, repeats: true) { timer in
                msElapsed += self.tickRate
                if msElapsed >= totalDuration {
                    timer.invalidate()

                    // Reset scroll for next color
                    onStateUpdate(FreshnessState(
                        currentColor: currentFreshnessColor,
                        previousColor: previousColor,
                        alpha: self.secondaryAlpha,
                        scrollProgress: 0
                    ))

                    if colorIndex < self.colorSequences.count - 1 {
                        onNewColor(
                            .init(
                                currentColor: self.colorSequences[colorIndex + 1],
                                previousColor: currentFreshnessColor,
                                sequenceNumber: colorIndex + 1,
                                colorStartTime: Date().timestampMilliseconds
                            )
                        )
                    }

                    self._showColorSequences(
                        colorIndex: colorIndex + 1,
                        previousColor: currentFreshnessColor,
                        height: height,
                        onStateUpdate: onStateUpdate,
                        onNewColor: onNewColor,
                        onComplete: onComplete
                    )
                } else {
                    let progress = CGFloat(msElapsed / totalDuration)
                    onStateUpdate(FreshnessState(
                        currentColor: currentFreshnessColor,
                        previousColor: previousColor,
                        alpha: self.secondaryAlpha,
                        scrollProgress: progress
                    ))
                }
            }
        }
    }
}

