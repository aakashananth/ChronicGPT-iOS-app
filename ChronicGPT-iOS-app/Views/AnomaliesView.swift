//
//  AnomaliesView.swift
//  ChronicGPT-iOS-app
//
//  Created on 12/6/25.
//

import SwiftUI

struct AnomaliesView: View {
    @ObservedObject var viewModel: HealthMetricsViewModel
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    if viewModel.isLoading && viewModel.metrics.isEmpty {
                        ProgressView("Loading metrics...")
                            .padding()
                    } else {
                        if viewModel.anomalousMetrics.isEmpty {
                            EmptyStateView(message: "No anomalies detected")
                        } else {
                            ForEach(viewModel.anomalousMetrics) { metric in
                                AnomalyCard(metric: metric)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Recent Anomalies")
            .refreshable {
                await viewModel.loadMetrics(days: 60)
            }
        }
    }
}

struct AnomalyCard: View {
    let metric: HealthMetric
    
    // Display severity straight from anomalySeverity (only when > 0)
    private var displaySeverity: Double {
        max(0, metric.anomalySeverity)
    }
    
    // Get all active anomaly flags
    // Note: We already filter by anomalySeverity > 0 at the view level,
    // so we just need to check if each flag is true
    private var activeAnomalies: [(title: String, value: Double?)] {
        var anomalies: [(title: String, value: Double?)] = []
        
        if metric.lowHrvFlag {
            anomalies.append(("Low HRV", metric.hrv))
        }
        if metric.highRhrFlag {
            anomalies.append(("High Resting HR", metric.restingHr))
        }
        if metric.lowSleepFlag {
            anomalies.append(("Low Sleep Score", metric.sleepScore))
        }
        if metric.lowRecoveryFlag {
            anomalies.append(("Low Recovery", metric.recoveryIndex))
        }
        if metric.lowMovementFlag {
            anomalies.append(("Low Movement", metric.movementIndex))
        }
        if metric.lowStepsFlag {
            anomalies.append(("Low Steps", metric.steps))
        }
        
        return anomalies
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header: Date and Severity
            HStack {
                Text(metric.formattedDate)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                // Severity indicator - yellow exclamation mark with severity number
                if displaySeverity > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.yellow)
                            .font(.caption)
                        
                        Text("Severity: \(Int(displaySeverity))")
                            .font(.caption)
                            .foregroundColor(.primary)
                    }
                }
            }
            
            // Anomalies Detected section
            VStack(alignment: .leading, spacing: 8) {
                Text("Anomalies Detected:")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                // Adaptive grid that wraps badges
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(activeAnomalies, id: \.title) { anomaly in
                        AnomalyBadge(title: anomaly.title, value: anomaly.value)
                    }
                }
            }
            
            // Associated Metrics (HRV, RHR, Sleep)
            HStack(spacing: 20) {
                if let hrv = metric.hrv {
                    MetricSummary(label: "HRV", value: hrv, unit: "ms")
                }
                if let rhr = metric.restingHr {
                    MetricSummary(label: "RHR", value: rhr, unit: "bpm")
                }
                if let sleep = metric.sleepScore {
                    MetricSummary(label: "Sleep", value: sleep, unit: "")
                }
            }
            .padding(.top, 4)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

struct AnomalyBadge: View {
    let title: String
    let value: Double?
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.caption2)
                .foregroundColor(.red)
            
            if let value = value {
                Text("\(title) \(formatValue(value))")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
            } else {
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.red.opacity(0.15))
        .cornerRadius(8)
    }
    
    private func formatValue(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(value))"
        } else {
            return String(format: "%.1f", value)
        }
    }
}

struct MetricSummary: View {
    let label: String
    let value: Double
    let unit: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            
            HStack(spacing: 2) {
                Text(formatValue(value))
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    private func formatValue(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(value))"
        } else {
            return String(format: "%.1f", value)
        }
    }
}


#Preview {
    AnomaliesView(viewModel: HealthMetricsViewModel())
}

