//
//  ChartsView.swift
//  ChronicGPT-iOS-app
//
//  Created on 12/6/25.
//

import SwiftUI
import Charts

struct ChartsView: View {
    @ObservedObject var viewModel: HealthMetricsViewModel
    @State private var selectedDays: Int = 30
    
    enum MetricType: String, CaseIterable {
        case hrv = "HRV"
        case restingHr = "Resting HR"
        case sleepScore = "Sleep Score"
        case steps = "Steps"
        case recoveryIndex = "Recovery Index"
    }
    
    private var filteredMetrics: [HealthMetric] {
        guard !viewModel.metrics.isEmpty else { return [] }
        
        // Sort metrics by date string (ascending)
        let sortedMetrics = viewModel.metrics.sorted { $0.metricDate < $1.metricDate }
        
        // Take the last N records (matches web behavior: last N rows)
        return Array(sortedMetrics.suffix(selectedDays))
    }
    
    // Get the date range for the current filter (for chart display)
    private func getFilterDateRange() -> (start: Date, end: Date)? {
        guard let first = filteredMetrics.first?.date,
              let last = filteredMetrics.last?.date else { return nil }
        return (first, last)
    }
    
    private func checkHRVDays() -> Int {
        let metricsWithHRV = viewModel.metrics.filter { $0.hrv != nil }
        let uniqueDatesWithHRV = Set(metricsWithHRV.map { $0.metricDate })
        return uniqueDatesWithHRV.count
    }

    private func formatValue(_ value: Double?) -> String {
        guard let value = value else { return "N/A" }
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(value))"
        } else {
            return String(format: "%.1f", value)
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Filter Picker + Info
                if !viewModel.metrics.isEmpty {
                    VStack(spacing: 8) {
                        Picker("Days", selection: $selectedDays) {
                            Text("7d").tag(7)
                            Text("14d").tag(14)
                            Text("30d").tag(30)
                        }
                        .pickerStyle(.segmented)
                        
                        VStack(spacing: 4) {
                            Text("Showing last \(selectedDays) records")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("Records available: \(filteredMetrics.count)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 24) // narrow width to roughly match tab bar
                }
                
                ScrollView {
                    VStack(spacing: 24) {
                        if viewModel.isLoading && viewModel.metrics.isEmpty {
                            ProgressView("Loading metrics...")
                                .padding()
                        } else if viewModel.metrics.isEmpty {
                            EmptyStateView(message: "No metrics available")
                        } else if filteredMetrics.isEmpty {
                            EmptyStateView(message: "No data for selected period")
                        } else {
                            // Charts for all key metrics
                            VStack(spacing: 16) {
                                ForEach(ChartMetric.allCases, id: \.self) { metric in
                                    MetricChartView(
                                        title: metric.title,
                                        metrics: filteredMetrics,
                                        dateRange: getFilterDateRange(),
                                        color: metric.color,
                                        valueProvider: metric.valueProvider
                                    )
                                }
                            }
                        }
                    }
                    .padding()
                }
                .id(selectedDays) // Force view refresh when filter changes
            }
            .navigationTitle("Charts")
            .refreshable {
                // Always fetch enough data to cover the fixed window (30 records) plus cushion
                await viewModel.loadMetrics(days: 60)
            }
        }
    }
}

struct MetricsTable: View {
    let metrics: [HealthMetric]
    let formatValue: (Double?) -> String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Last 30 Days")
                    .font(.headline)
                Spacer()
            }
            
            // Header
            HStack {
                Text("DATE").font(.caption).foregroundColor(.secondary)
                Spacer()
                Text("HRV").font(.caption).foregroundColor(.secondary)
                Spacer()
                Text("RHR").font(.caption).foregroundColor(.secondary)
                Spacer()
                Text("SLEEP").font(.caption).foregroundColor(.secondary)
                Spacer()
                Text("STEPS").font(.caption).foregroundColor(.secondary)
            }
            
            Divider()
            
            ForEach(metrics.reversed()) { metric in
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
                Divider()
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

struct MetricChartView: View {
    let title: String
    let metrics: [HealthMetric]
    let dateRange: (start: Date, end: Date)?
    let color: Color
    let valueProvider: (HealthMetric) -> Double?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
            if #available(iOS 16.0, *) {
                Chart {
                    ForEach(metrics) { metric in
                        if let date = metric.date, let value = valueProvider(metric) {
                            LineMark(
                                x: .value("Date", date, unit: .day),
                                y: .value(title, value)
                            )
                            .foregroundStyle(color)
                            .interpolationMethod(.catmullRom)
                            
                            PointMark(
                                x: .value("Date", date, unit: .day),
                                y: .value(title, value)
                            )
                            .foregroundStyle(color)
                            .symbolSize(60)
                        }
                    }
                }
                .frame(height: 220)
                .chartXScale(domain: {
                    if let dateRange = dateRange {
                        return dateRange.start...dateRange.end
                    } else if let first = metrics.first?.date, let last = metrics.last?.date {
                        return first...last
                    } else {
                        let today = Date()
                        return today...today
                    }
                }())
                .chartXAxis {
                    if let dateRange = dateRange {
                        let dayCount = Calendar.current.dateComponents([.day], from: dateRange.start, to: dateRange.end).day ?? 0
                        let stride = max(1, dayCount / 5) // fewer labels to reduce overlap
                        AxisMarks(values: .stride(by: .day, count: stride)) { _ in
                            AxisGridLine()
                            AxisValueLabel(format: .dateTime.month().day(), centered: true)
                        }
                    } else {
                        let stride = max(1, metrics.count / 5)
                        AxisMarks(values: .stride(by: .day, count: stride)) { _ in
                            AxisGridLine()
                            AxisValueLabel(format: .dateTime.month().day(), centered: true)
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
            } else {
                Text("Charts require iOS 16+")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

private enum ChartMetric: CaseIterable {
    case hrv, restingHr, sleep, steps, recovery
    
    var title: String {
        switch self {
        case .hrv: return "HRV Trend"
        case .restingHr: return "Resting HR Trend"
        case .sleep: return "Sleep Score Trend"
        case .steps: return "Steps Trend"
        case .recovery: return "Recovery Index Trend"
        }
    }
    
    var color: Color {
        switch self {
        case .hrv: return .blue
        case .restingHr: return .red
        case .sleep: return .green
        case .steps: return .orange
        case .recovery: return .purple
        }
    }
    
    var valueProvider: (HealthMetric) -> Double? {
        switch self {
        case .hrv: return { $0.hrv }
        case .restingHr: return { $0.restingHr }
        case .sleep: return { $0.sleepScore }
        case .steps: return { $0.steps }
        case .recovery: return { $0.recoveryIndex }
        }
    }
}

#Preview {
    ChartsView(viewModel: HealthMetricsViewModel())
}

