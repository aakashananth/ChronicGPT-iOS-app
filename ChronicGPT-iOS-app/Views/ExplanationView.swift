//
//  ExplanationView.swift
//  ChronicGPT-iOS-app
//
//  Created on 12/6/25.
//

import SwiftUI

struct ExplanationView: View {
    @ObservedObject var viewModel: HealthMetricsViewModel
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if isLoading {
                        ProgressView("Loading explanation...")
                            .padding()
                    } else if let error = viewModel.errorMessage, !error.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 48))
                                .foregroundColor(.orange)
                            
                            Text("Error Loading Explanation")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            Text(error)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                            
                            Button("Retry") {
                                Task {
                                    await refreshExplanation()
                                }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding()
                    } else if let explanation = viewModel.latestExplanation {
                        ExplanationCard(explanation: explanation)
                    } else {
                        EmptyStateView(message: "No explanation available")
                    }
                }
                .padding()
            }
            .navigationTitle("AI Explanation")
            .refreshable {
                await refreshExplanation()
            }
            .task {
                await refreshExplanation()
            }
        }
    }
    
    private func refreshExplanation() async {
        isLoading = true
        
        // Strategy: Try to fetch explanation for the latest metric date first
        // Then fallback to yesterday's explanation (/latest endpoint)
        // This matches the web app's behavior
        
        if let latestMetric = viewModel.latestMetric {
            let latestDate = latestMetric.metricDate
            print("ExplanationView: Attempting to fetch explanation for latest metric date: \(latestDate)")
            
            // Try fetching for the latest metric date
            await viewModel.loadExplanation(for: latestDate)
            
            // If that fails, try fetching yesterday's explanation as fallback
            if viewModel.latestExplanation == nil {
                print("ExplanationView: No explanation for \(latestDate), trying /latest endpoint (yesterday's explanation)")
                await viewModel.loadLatestExplanation()
            }
        } else {
            // No metrics yet, just try /latest (yesterday's explanation)
            print("ExplanationView: No metrics available, trying /latest endpoint")
            await viewModel.loadLatestExplanation()
        }
        
        isLoading = false
    }
}

struct ExplanationCard: View {
    let explanation: Explanation
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Daily AI Summary")
                        .font(.headline)
                    
                    Text(explanation.formattedDate)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "brain.head.profile")
                    .font(.title2)
                    .foregroundColor(.blue)
            }
            
            Divider()
            
            // Explanation text
            VStack(alignment: .leading, spacing: 12) {
                Text("Summary")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                Text(explanation.explanation)
                    .font(.body)
                    .lineSpacing(4)
            }
            
            // Insights
            if !explanation.insights.isEmpty {
                Divider()
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Key Insights")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(explanation.insights, id: \.self) { insight in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "lightbulb.fill")
                                    .foregroundColor(.yellow)
                                    .font(.caption)
                                
                                Text(insight)
                                    .font(.subheadline)
                            }
                        }
                    }
                }
            }
            
            // Flags
            if !explanation.flags.isEmpty {
                Divider()
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Flags")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    WrappingHStack(items: explanation.flags) { flag in
                        Text(flag)
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.orange)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.orange.opacity(0.2))
                            .cornerRadius(8)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 2)
    }
}

// Simple wrapping HStack for flags
struct WrappingHStack<Content: View, Item: Hashable>: View {
    let items: [Item]
    let content: (Item) -> Content
    let spacing: CGFloat
    
    init(items: [Item], spacing: CGFloat = 8, @ViewBuilder content: @escaping (Item) -> Content) {
        self.items = items
        self.spacing = spacing
        self.content = content
    }
    
    var body: some View {
        GeometryReader { geometry in
            let rows = calculateRows(availableWidth: geometry.size.width)
            VStack(alignment: .leading, spacing: spacing) {
                ForEach(rows.indices, id: \.self) { index in
                    HStack(spacing: spacing) {
                        ForEach(rows[index], id: \.self) { item in
                            content(item)
                        }
                        Spacer()
                    }
                }
            }
        }
        .frame(height: estimatedHeight)
    }
    
    private var estimatedHeight: CGFloat {
        // Rough estimate: assume 2-3 items per row
        let rows = max(1, items.count / 2)
        return CGFloat(rows) * 30 + CGFloat(max(0, rows - 1)) * spacing
    }
    
    private func calculateRows(availableWidth: CGFloat) -> [[Item]] {
        var result: [[Item]] = []
        var currentRow: [Item] = []
        var currentWidth: CGFloat = 0
        
        // Estimate width per flag badge (rough approximation)
        let estimatedWidth: CGFloat = 100
        
        for item in items {
            if currentWidth + estimatedWidth > availableWidth && !currentRow.isEmpty {
                result.append(currentRow)
                currentRow = [item]
                currentWidth = estimatedWidth
            } else {
                currentRow.append(item)
                currentWidth += estimatedWidth + spacing
            }
        }
        
        if !currentRow.isEmpty {
            result.append(currentRow)
        }
        
        return result.isEmpty ? [[]] : result
    }
}

#Preview {
    ExplanationView(viewModel: HealthMetricsViewModel())
}

