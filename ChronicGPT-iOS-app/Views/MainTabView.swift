//
//  MainTabView.swift
//  ChronicGPT-iOS-app
//
//  Created on 12/6/25.
//

import SwiftUI

struct MainTabView: View {
    @StateObject private var viewModel = HealthMetricsViewModel()
    
    var body: some View {
        TabView {
            HomeView(viewModel: viewModel)
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
            
            ChartsView(viewModel: viewModel)
                .tabItem {
                    Label("Charts", systemImage: "chart.line.uptrend.xyaxis")
                }
            
            AnomaliesView(viewModel: viewModel)
                .tabItem {
                    Label("Anomalies", systemImage: "exclamationmark.triangle.fill")
                }
            
            ExplanationView(viewModel: viewModel)
                .tabItem {
                    Label("Explanation", systemImage: "brain.head.profile")
                }
        }
        .preferredColorScheme(.dark)
        .task {
            // Load more days initially to ensure we get all available data
            await viewModel.loadMetrics(days: 60)
            
            // Load explanation for the latest metric date (matching web app behavior)
            // Try latest metric date first, then fallback to /latest (yesterday)
            if let latestMetric = viewModel.latestMetric {
                let latestDate = latestMetric.metricDate
                print("MainTabView: Loading explanation for latest metric date: \(latestDate)")
                await viewModel.loadExplanation(for: latestDate)
                
                // If that fails, try yesterday's explanation
                if viewModel.latestExplanation == nil {
                    print("MainTabView: No explanation for \(latestDate), trying /latest endpoint")
                    await viewModel.loadLatestExplanation()
                }
            } else {
                // No metrics yet, just try /latest
                await viewModel.loadLatestExplanation()
            }
        }
    }
}

#Preview {
    MainTabView()
}

