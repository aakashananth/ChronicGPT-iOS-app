# ChronicGPT iOS App

A mobile iOS application for viewing health metrics and AI-powered explanations, mirroring the functionality of the web dashboard.

## Features

- **Home Tab**: Displays readiness score, key health metrics (HRV, Resting HR, Sleep Score, Steps), and quick stats
- **Charts Tab**: Interactive trend visualizations for all health metrics
- **Recent Anomalies Tab**: List of detected anomalies with severity indicators
- **Explanation Tab**: AI-generated daily summaries with insights and flags

## Setup

### 1. Configure API Endpoint

Before running the app, you need to update the Lambda Function URL in `APIService.swift`:

1. Open `ChronicGPT-iOS-app/Services/APIService.swift`
2. Replace `YOUR_FUNCTION_URL` with your actual Lambda Function URL:
   ```swift
   private let baseURL = "https://abc123xyz.lambda-url.us-east-1.on.aws"
   ```

### 2. Deploy Lambda Function

Make sure your Lambda function is deployed and accessible. See `chronicgpt-aws/lambda_api_server/README.md` for deployment instructions.

### 3. Build and Run

1. Open `ChronicGPT-iOS-app.xcodeproj` in Xcode
2. Select your target device or simulator
3. Build and run (⌘R)

## Requirements

- iOS 16.0+ (for Swift Charts support)
- Xcode 15.0+
- Swift 5.0+

## Architecture

- **Models**: `HealthMetric`, `Explanation` - Data structures matching API responses
- **Services**: `APIService` - Handles network requests to Lambda Function URL
- **ViewModels**: `HealthMetricsViewModel` - Manages app state and data loading
- **Views**: 
  - `HomeView` - Dashboard with readiness score and metrics
  - `ChartsView` - Trend visualizations using Swift Charts
  - `AnomaliesView` - List of anomalous health metrics
  - `ExplanationView` - AI-generated explanations
  - `MainTabView` - Bottom tab navigation container

## API Endpoints

The app expects the following endpoints from your Lambda Function URL:

- `GET /api/metrics/latest?days=30` - Returns health metrics
- `GET /api/explanations/latest` - Returns latest AI explanation

See `chronicgpt-aws/lambda_api_server/README.md` for API documentation.

