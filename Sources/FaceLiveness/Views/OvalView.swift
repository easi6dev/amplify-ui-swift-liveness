//
// Copyright Amazon.com Inc. or its affiliates.
// All Rights Reserved.
//
// SPDX-License-Identifier: Apache-2.0
//

import Foundation
import UIKit

class OvalView: UIView {
    let ovalFrame: CGRect

    init(frame: CGRect, ovalFrame: CGRect) {
        self.ovalFrame = ovalFrame
        super.init(frame: frame)
        backgroundColor = .clear
    }

    override func draw(_ rect: CGRect) {
        // Create circular background mask (semi-transparent overlay outside of oval)
        let mask = UIBezierPath(rect: bounds)
        let oval = UIBezierPath(ovalIn: ovalFrame)
        mask.append(oval.reversing())

        UIColor.white.withAlphaComponent(0.9).setFill()
        mask.fill()

        // Draw oval stroke
        UIColor.clear.setFill()
        UIColor.white.setStroke()
        oval.lineWidth = 4
        oval.stroke()
    }

    required init?(coder: NSCoder) { nil }
}
