# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Amplify UI FaceLiveness for SwiftUI provides a UI component for Amazon Rekognition Face Liveness, helping developers verify real users vs. spoofs. This is a Swift Package Manager (SPM) library targeting iOS 14+.

## Build and Test Commands

### Building
```bash
# Build the package
swift build

# Or using xcodebuild
xcodebuild build -scheme FaceLiveness -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 16 Pro Max,OS=18.5'
```

### Running Tests
```bash
# Run all unit tests
swift test

# Or using xcodebuild with coverage
xcodebuild test -scheme FaceLiveness -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 16 Pro Max,OS=18.5' -enableCodeCoverage YES
```

### Using Fastlane
```bash
# Release unstable version (pre-release)
bundle exec fastlane unstable

# Release stable version
bundle exec fastlane release
```

## Architecture

### Core Module Structure
- **FaceLiveness** - Main library target (Sources/FaceLiveness/)

### Key Components

#### AV (Audio/Video Layer)
Handles video capture and chunking for liveness detection:
- `LivenessCaptureSession` - Manages AVFoundation camera session
- `VideoChunker` - Processes and chunks video data for streaming to Rekognition
- `OutputSampleBufferCapturer` - Captures video frames from camera

#### FaceDetection
On-device face detection using ML models:
- `FaceDetector` - Main face detection coordinator
- `BlazeFace/` - Contains ML model implementation (face_detection_short_range.mlmodelc)
- `Instructor` - Provides real-time user guidance based on face position

#### Views
SwiftUI views organized by screen:
- `Liveness/` - Main liveness detection UI and view model (`FaceLivenessDetectionView`, `LivenessStateMachine`)
- `GetReadyPage/` - Pre-check camera preview screen
- `CameraPermission/` - Handles camera permission requests
- `Freshness/` - Color-based freshness challenge UI
- `Instruction/` - Instructional overlay components

#### State Management
`LivenessStateMachine` drives the liveness flow through states: initializing → camera permissions → get ready → recording → processing → completed/error

### Dependencies
- **amplify-swift** (v2.49.0+) - Provides:
  - `AWSPluginsCore` - Core AWS functionality
  - `AWSCognitoAuthPlugin` - Authentication
  - `AWSPredictionsPlugin` - ML/AI predictions integration

### HostApp
Example iOS app demonstrating FaceLiveness integration. Requires:
- Amplify backend with Auth category (Cognito)
- API Gateway endpoints for creating/retrieving liveness sessions
- Rekognition permissions via IAM inline policy

See `HostApp/README.md` for complete setup instructions.

## Testing Structure

- `Tests/FaceLivenessTests/` - Unit tests with mocks for AWS services and face detection
- `Tests/IntegrationTestApp/` - Integration testing app
- `HostApp/HostAppUITests/` - UI tests for the sample app

## Release Process

1. Work against the `main` branch
2. Use fastlane for versioning (updates `Sources/FaceLiveness/Utilities/UserAgent.swift`)
3. Release branches trigger automated workflows:
   - Build validation
   - Unit tests with codecov
   - Fortify security scan
   - Automated tagging and changelog generation

## Resources

- ML model: `face_detection_short_range.mlmodelc` (bundled, copy resource)
- Localization: `Resources/Base.lproj/Localizable.strings`
- Documentation: https://ui.docs.amplify.aws/swift/connected-components/liveness
