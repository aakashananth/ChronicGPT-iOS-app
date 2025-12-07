//
//  HomeView.swift
//  ChronicGPT-iOS-app
//
//  Created on 12/6/25.
//

import SwiftUI

struct HomeView: View {
    @ObservedObject var viewModel: HealthMetricsViewModel
    @State private var selectedMetric: HealthMetric?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if viewModel.isLoading && viewModel.metrics.isEmpty {
                        ProgressView("Loading metrics...")
                            .padding()
                    } else if let error = viewModel.errorMessage {
                        ErrorView(message: error) {
                            Task {
                                await viewModel.loadMetrics(days: 60)
                            }
                        }
                    } else if let latest = viewModel.latestMetric {
                        // Ensure we have a selection (default to latest)
                        let activeMetric = selectedMetric ?? latest
                        
                        // Readiness Score Card
                        ReadinessScoreCard(metric: activeMetric, viewModel: viewModel)
                        
                        // Key Metrics Grid
                        KeyMetricsGrid(metric: activeMetric, viewModel: viewModel)
                        
                        // Quick Stats
                        QuickStatsView(viewModel: viewModel)
                        
                        // Last 30 days table with selection
                        HomeMetricsTable(
                            metrics: lastThirtyMetrics(),
                            selected: activeMetric,
                            onSelect: { metric in
                                selectedMetric = metric
                            }
                        )
                    } else {
                        EmptyStateView(message: "No metrics available")
                    }
                }
                .padding()
            }
            .navigationTitle("Health Dashboard")
            .refreshable {
                await viewModel.loadMetrics(days: 60)
            }
            .onChange(of: viewModel.metrics.map { $0.metricDate }) {
                if let sel = selectedMetric,
                   viewModel.metrics.contains(where: { $0.metricDate == sel.metricDate }) {
                    return
                }
                if let latest = viewModel.latestMetric {
                    selectedMetric = latest
                }
            }
            .onAppear {
                if selectedMetric == nil, let latest = viewModel.latestMetric {
                    selectedMetric = latest
                }
            }
        }
    }
    
    private func lastThirtyMetrics() -> [HealthMetric] {
        let sorted = viewModel.metrics.sorted { $0.metricDate < $1.metricDate }
        return Array(sorted.suffix(30)).reversed() // most recent first in table
    }
}

struct ReadinessScoreCard: View {
    let metric: HealthMetric
    let viewModel: HealthMetricsViewModel
    
    var computedScore: Double? {
        metric.readinessScore ?? viewModel.computeReadinessScore(for: metric)
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    if let date = metric.date {
                        Text(date, style: .date)
                            .font(.headline)
                            .foregroundColor(.primary)
                    }
                    Text("Overall health readiness score")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                if let score = computedScore {
                    Text("\(Int(score))")
                        .font(.system(size: 64, weight: .bold))
                        .foregroundColor(scoreColor(score))
                    
                    Text("/ 100")
                        .font(.title2)
                        .foregroundColor(.secondary)
                } else {
                    Text("N/A")
                        .font(.system(size: 64, weight: .bold))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if let score = computedScore {
                    Text(scoreStatus(score))
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(statusTextColor(score))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(statusBackgroundColor(score))
                        .cornerRadius(16)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 2)
    }
    
    private func scoreColor(_ score: Double) -> Color {
        if score >= 70 {
            return .green
        } else if score >= 50 {
            return .yellow
        } else {
            return .red
        }
    }
    
    private func scoreStatus(_ score: Double) -> String {
        if score >= 70 {
            return "Optimal"
        } else if score >= 50 {
            return "Moderate"
        } else {
            return "Low"
        }
    }
    
    private func statusTextColor(_ score: Double) -> Color {
        if score >= 70 {
            return .green
        } else if score >= 50 {
            return .yellow
        } else {
            return .red
        }
    }
    
    private func statusBackgroundColor(_ score: Double) -> Color {
        if score >= 70 {
            return Color.green.opacity(0.2)
        } else if score >= 50 {
            return Color.yellow.opacity(0.2)
        } else {
            return Color.red.opacity(0.2)
        }
    }
}

struct KeyMetricsGrid: View {
    let metric: HealthMetric
    let viewModel: HealthMetricsViewModel
    
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            let prevDay = viewModel.previousDayMetric(for: metric)
            
            MetricCard(
                title: "HRV",
                value: metric.hrv,
                unit: "ms",
                isAnomalous: metric.lowHrvFlag && metric.anomalySeverity > 0,
                baseline: metric.hrvBaseline,
                trend: viewModel.calculateTrend(current: metric.hrv, previous: prevDay?.hrv, lowerIsBetter: false)
            )
            
            MetricCard(
                title: "Resting HR",
                value: metric.restingHr,
                unit: "bpm",
                isAnomalous: metric.highRhrFlag && metric.anomalySeverity > 0,
                baseline: metric.rhrBaseline,
                trend: viewModel.calculateTrend(current: metric.restingHr, previous: prevDay?.restingHr, lowerIsBetter: true)
            )
            
            MetricCard(
                title: "Sleep Score",
                value: metric.sleepScore,
                unit: "",
                isAnomalous: metric.lowSleepFlag && metric.anomalySeverity > 0,
                trend: viewModel.calculateTrend(current: metric.sleepScore, previous: prevDay?.sleepScore, lowerIsBetter: false)
            )
            
            MetricCard(
                title: "Steps",
                value: metric.steps,
                unit: "",
                isAnomalous: metric.lowStepsFlag && metric.anomalySeverity > 0,
                baseline: metric.stepsBaseline,
                trend: viewModel.calculateTrend(current: metric.steps, previous: prevDay?.steps, lowerIsBetter: false)
            )
        }
    }
}

struct MetricCard: View {
    let title: String
    let value: Double?
    let unit: String
    let isAnomalous: Bool
    var baseline: Double? = nil
    var trend: HealthMetricsViewModel.Trend? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(isAnomalous ? .red : .secondary)
                Spacer()
                if let trend = trend {
                    HStack(spacing: 2) {
                        Image(systemName: trendIcon(trend.direction))
                            .font(.caption2)
                        Text("\(Int(trend.percent))%")
                            .font(.caption2)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(trend.isGood ? .green : (trend.direction == .neutral ? .secondary : .red))
                }
            }
            
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                if let value = value {
                    Text(formatValue(value))
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(isAnomalous ? .red : .primary)
                    
                    if !unit.isEmpty {
                        Text(unit)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                } else {
                    Text("N/A")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                }
            }
            
            if let baseline = baseline, let currentValue = value {
                Text("Baseline: \(formatValue(baseline))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.gray.opacity(0.2))
                            .frame(height: 6)
                        
                        let progress = min(100, (currentValue / baseline) * 100)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(progressColor(progress))
                            .frame(width: geometry.size.width * CGFloat(progress) / 100, height: 6)
                    }
                }
                .frame(height: 6)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isAnomalous ? Color.red.opacity(0.1) : Color(.systemBackground))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isAnomalous ? Color.red.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }
    
    private func formatValue(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(value))"
        } else {
            return String(format: "%.1f", value)
        }
    }
    
    private func trendIcon(_ direction: HealthMetricsViewModel.Trend.Direction) -> String {
        switch direction {
        case .up: return "arrow.up"
        case .down: return "arrow.down"
        case .neutral: return "arrow.right"
        }
    }
    
    private func progressColor(_ percent: Double) -> Color {
        if percent >= 100 {
            return .green
        } else if percent >= 70 {
            return .blue
        } else if percent >= 50 {
            return .yellow
        } else {
            return .red
        }
    }
}

struct QuickStatsView: View {
    @ObservedObject var viewModel: HealthMetricsViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("QUICK STATS")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .tracking(1)
            
            // First row: Avg Readiness and Anomalous Days
            HStack(spacing: 20) {
                StatItem(
                    label: "Avg Readiness",
                    value: viewModel.averageReadinessScore != nil ? String(format: "%.1f", viewModel.averageReadinessScore!) : "N/A"
                )
                
                StatItem(
                    label: "Anomalous Days",
                    value: "\(viewModel.anomalousDaysCount) / \(viewModel.metrics.count)"
                )
            }
            
            // Second row: Good Streak and Bad Streak
            HStack(spacing: 20) {
                StatItem(
                    label: "Good Streak",
                    value: "\(viewModel.streaks.good) days",
                    valueColor: .green
                )
                
                StatItem(
                    label: "Bad Streak",
                    value: "\(viewModel.streaks.bad) days",
                    valueColor: .red
                )
            }
            
            // Best/Worst Days
            if let bestWorst = viewModel.bestWorstDays {
                Divider()
                
                HStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Best Day")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        HStack(spacing: 4) {
                            Text(bestWorst.best.formattedDate)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Text("(\(Int(bestWorst.best.readinessScore ?? 0)))")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }
                        .foregroundColor(.green)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Worst Day")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        HStack(spacing: 4) {
                            Text(bestWorst.worst.formattedDate)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Text("(\(Int(bestWorst.worst.readinessScore ?? 0)))")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }
                        .foregroundColor(.red)
                    }
                }
            }
            
            // Week-over-Week Comparison
            if let weekComp = viewModel.weekComparison {
                Divider()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Week-over-Week")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    HStack(spacing: 4) {
                        Text("This: \(String(format: "%.1f", weekComp.currentWeekAvg))")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text("vs")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("Last: \(String(format: "%.1f", weekComp.previousWeekAvg))")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        if weekComp.change != 0 {
                            Text("(\(weekComp.change > 0 ? "+" : "")\(String(format: "%.1f", weekComp.change)))")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(weekComp.change > 0 ? .green : .red)
                        }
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

struct StatItem: View {
    let label: String
    let value: String
    var valueColor: Color = .primary
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(valueColor)
        }
    }
}

struct HomeMetricsTable: View {
    let metrics: [HealthMetric]
    let selected: HealthMetric
    let onSelect: (HealthMetric) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Last 30 Days")
                    .font(.headline)
                Spacer()
            }
            
            // Header
            HStack {
                Text("DATE")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("HRV")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(width: 50, alignment: .trailing)
                Text("RHR")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(width: 50, alignment: .trailing)
                Text("SLEEP")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(width: 50, alignment: .trailing)
                Text("STEPS")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(width: 70, alignment: .trailing)
            }
            
            Divider()
            
            ForEach(metrics) { metric in
                let isSelected = metric.metricDate == selected.metricDate
                let isAnomalous = metric.anomalySeverity > 0 // Match anomalies tab logic
                Button {
                    onSelect(metric)
                } label: {
                    HStack(alignment: .center) {
                        Text(metric.formattedDate)
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(formatValue(metric.hrv))
                            .font(.subheadline)
                            .frame(width: 50, alignment: .trailing)
                        Text(formatValue(metric.restingHr))
                            .font(.subheadline)
                            .frame(width: 50, alignment: .trailing)
                        Text(formatValue(metric.sleepScore))
                            .font(.subheadline)
                            .frame(width: 50, alignment: .trailing)
                        Text(formatValue(metric.steps))
                            .font(.subheadline)
                            .frame(width: 70, alignment: .trailing)
                    }
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .background(
                    isSelected
                        ? Color.blue.opacity(0.08)
                        : (isAnomalous ? Color.red.opacity(0.1) : Color(.systemBackground))
                )
                .cornerRadius(8)
                
                Divider()
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
    
    private func formatValue(_ value: Double?) -> String {
        guard let value = value else { return "N/A" }
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(value))"
        } else {
            return String(format: "%.1f", value)
        }
    }
    
}

struct ErrorView: View {
    let message: String
    let retryAction: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            
            Text("Error")
                .font(.headline)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Retry", action: retryAction)
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

struct EmptyStateView: View {
    let message: String
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.bar.doc.horizontal")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}

#Preview {
    HomeView(viewModel: HealthMetricsViewModel())
}

