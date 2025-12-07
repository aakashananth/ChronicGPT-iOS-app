//
//  HealthMetricsViewModel.swift
//  ChronicGPT-iOS-app
//
//  Created on 12/6/25.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class HealthMetricsViewModel: ObservableObject {
    @Published var metrics: [HealthMetric] = []
    @Published var latestExplanation: Explanation?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let apiService = APIService.shared
    
    @Published var daysWithHRVData: Int = 0
    
    func loadMetrics(days: Int = 30) async {
        isLoading = true
        errorMessage = nil
        
        do {
            var fetchedMetrics = try await apiService.fetchLatestMetrics(days: days)
            
            // Compute readiness scores for metrics that don't have them
            fetchedMetrics = fetchedMetrics.map { metric in
                let updatedMetric = metric
                if updatedMetric.readinessScore == nil {
                    // Use reflection to update readinessScore
                    // Since HealthMetric is a struct, we need to create a new instance
                    // For now, we'll compute it on-demand in the view
                }
                return updatedMetric
            }
            
            metrics = fetchedMetrics.sorted { $0.metricDate < $1.metricDate }
            
            // Debug: Check what dates we actually received
            let uniqueDates = Set(fetchedMetrics.map { $0.metricDate }).sorted()
            print("API returned \(fetchedMetrics.count) metrics")
            print("Unique dates received: \(uniqueDates.count)")
            print("Date range: \(uniqueDates.first ?? "N/A") to \(uniqueDates.last ?? "N/A")")
            if uniqueDates.count <= 10 {
                print("All dates: \(uniqueDates.joined(separator: ", "))")
            }
            
            // Calculate days with HRV data
            let metricsWithHRV = fetchedMetrics.filter { $0.hrv != nil }
            let uniqueDatesWithHRV = Set(metricsWithHRV.map { $0.metricDate })
            daysWithHRVData = uniqueDatesWithHRV.count
        } catch {
            errorMessage = error.localizedDescription
            print("Error loading metrics: \(error)")
        }
        
        isLoading = false
    }
    
    func loadLatestExplanation() async {
        errorMessage = nil
        do {
            latestExplanation = try await apiService.fetchLatestExplanation()
        } catch {
            if case APIError.notFound = error {
                latestExplanation = nil
                errorMessage = nil // Not found is not an error, just means no explanation available
            } else {
                errorMessage = "Failed to load explanation: \(error.localizedDescription)"
                print("Error loading explanation: \(error)")
            }
        }
    }
    
    /// Fetch explanation for a given date; if not found, leave latestExplanation unchanged or set to nil
    func loadExplanation(for date: String) async {
        errorMessage = nil
        do {
            latestExplanation = try await apiService.fetchExplanation(for: date)
        } catch {
            if case APIError.notFound = error {
                latestExplanation = nil
                errorMessage = nil // Not found is not an error, just means no explanation available
            } else {
                errorMessage = "Failed to load explanation for \(date): \(error.localizedDescription)"
                print("Error loading explanation for \(date): \(error)")
            }
        }
    }
    
    var latestMetric: HealthMetric? {
        metrics.last
    }
    
    var anomalousMetrics: [HealthMetric] {
        // Match web app: only show metrics with anomaly_severity > 0
        // The web app filters anomalies by severity, not just is_anomalous flag
        metrics.filter { $0.anomalySeverity > 0 }.sorted { $0.metricDate > $1.metricDate }
    }
    
    var averageReadinessScore: Double? {
        // Compute readiness scores for metrics that don't have them
        let scores = metrics.compactMap { metric -> Double? in
            metric.readinessScore ?? computeReadinessScore(for: metric)
        }
        guard !scores.isEmpty else { return nil }
        return scores.reduce(0, +) / Double(scores.count)
    }
    
    // MARK: - Readiness Score Calculation
    
    /// Compute readiness score from health metrics (matching web app logic)
    func computeReadinessScore(for metric: HealthMetric) -> Double? {
        var weightedScores: [(score: Double, weight: Double)] = []
        
        // HRV component (0-100, normalized assuming range 20-100ms) - 25% weight
        if let hrv = metric.hrv {
            let hrvScore = min(100, max(0, ((hrv - 20) / 80) * 100))
            weightedScores.append((score: hrvScore, weight: 0.25))
        }
        
        // Sleep score component (already 0-100) - 25% weight
        if let sleepScore = metric.sleepScore {
            weightedScores.append((score: sleepScore, weight: 0.25))
        }
        
        // Recovery index component (already 0-100) - 20% weight
        if let recoveryIndex = metric.recoveryIndex {
            weightedScores.append((score: recoveryIndex, weight: 0.20))
        }
        
        // Resting HR component (inverse: lower is better, normalized assuming range 40-90 bpm) - 15% weight
        if let restingHr = metric.restingHr {
            let rhrScore = min(100, max(0, ((90 - restingHr) / 50) * 100))
            weightedScores.append((score: rhrScore, weight: 0.15))
        }
        
        // Movement/Steps component - 10% weight
        if let movementIndex = metric.movementIndex {
            weightedScores.append((score: movementIndex, weight: 0.10))
        } else if let steps = metric.steps {
            let stepsScore = min(100, (steps / 15000) * 100)
            weightedScores.append((score: stepsScore, weight: 0.10))
        }
        
        // Need at least 2 components to compute a meaningful score
        guard weightedScores.count >= 2 else { return nil }
        
        let totalWeight = weightedScores.reduce(0) { $0 + $1.weight }
        let weightedSum = weightedScores.reduce(0) { $0 + ($1.score * $1.weight) }
        
        let score = totalWeight > 0 ? weightedSum / totalWeight : 0
        return min(100, max(0, round(score)))
    }
    
    // MARK: - Trend Calculation
    
    struct Trend {
        let direction: Direction
        let percent: Double
        let isGood: Bool
        
        enum Direction {
            case up, down, neutral
        }
    }
    
    /// Calculate trend comparing current metric to previous day
    func calculateTrend(current: Double?, previous: Double?, lowerIsBetter: Bool = false) -> Trend? {
        guard let current = current, let previous = previous, previous != 0 else { return nil }
        
        let percent = ((current - previous) / previous) * 100
        guard abs(percent) >= 1 else {
            return Trend(direction: .neutral, percent: 0, isGood: false)
        }
        
        let direction: Trend.Direction = percent > 0 ? .up : .down
        // For metrics where lower is better: decrease (down) is good, increase (up) is bad
        // For metrics where higher is better: increase (up) is good, decrease (down) is bad
        let isGood = lowerIsBetter ? (direction == .down) : (direction == .up)
        
        return Trend(direction: direction, percent: abs(percent), isGood: isGood)
    }
    
    /// Get previous day's metric for a given metric
    func previousDayMetric(for metric: HealthMetric) -> HealthMetric? {
        guard let date = metric.date else { return nil }
        let calendar = Calendar.current
        guard let previousDate = calendar.date(byAdding: .day, value: -1, to: date) else { return nil }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let previousDateString = formatter.string(from: previousDate)
        
        return metrics.first { $0.metricDate == previousDateString }
    }
    
    // MARK: - Streaks
    
    struct Streaks {
        let good: Int
        let bad: Int
    }
    
    var streaks: Streaks {
        let sorted = metrics.sorted { $0.metricDate < $1.metricDate }
        
        var goodStreak = 0
        var badStreak = 0
        
        // Calculate good streak (non-anomalous days) from the end
        for i in stride(from: sorted.count - 1, through: 0, by: -1) {
            if !sorted[i].isAnomalous && sorted[i].readinessScore != nil {
                goodStreak += 1
            } else {
                break
            }
        }
        
        // Calculate bad streak (anomalous days) from the end
        for i in stride(from: sorted.count - 1, through: 0, by: -1) {
            if sorted[i].isAnomalous {
                badStreak += 1
            } else {
                break
            }
        }
        
        return Streaks(good: goodStreak, bad: badStreak)
    }
    
    // MARK: - Best/Worst Days
    
    struct BestWorstDays {
        let best: HealthMetric
        let worst: HealthMetric
    }
    
    var bestWorstDays: BestWorstDays? {
        // Compute readiness scores for all metrics
        let metricsWithScores = metrics.compactMap { metric -> (metric: HealthMetric, score: Double)? in
            let score = metric.readinessScore ?? computeReadinessScore(for: metric)
            guard let score = score else { return nil }
            return (metric: metric, score: score)
        }
        
        guard !metricsWithScores.isEmpty else { return nil }
        
        let sorted = metricsWithScores.sorted { $0.score > $1.score }
        return BestWorstDays(best: sorted.first!.metric, worst: sorted.last!.metric)
    }
    
    // MARK: - Week-over-Week Comparison
    
    struct WeekComparison {
        let currentWeekAvg: Double
        let previousWeekAvg: Double
        let change: Double
    }
    
    var weekComparison: WeekComparison? {
        guard metrics.count >= 14 else { return nil }
        let sorted = metrics.sorted { $0.metricDate < $1.metricDate }
        
        let currentWeek = Array(sorted.suffix(7))
        let previousWeek = Array(sorted.suffix(14).prefix(7))
        
        guard !currentWeek.isEmpty && !previousWeek.isEmpty else { return nil }
        
        // Compute readiness scores for metrics that don't have them
        let currentWeekValid = currentWeek.compactMap { metric -> Double? in
            metric.readinessScore ?? computeReadinessScore(for: metric)
        }
        let previousWeekValid = previousWeek.compactMap { metric -> Double? in
            metric.readinessScore ?? computeReadinessScore(for: metric)
        }
        
        guard !currentWeekValid.isEmpty && !previousWeekValid.isEmpty else { return nil }
        
        let currentAvg = currentWeekValid.reduce(0, +) / Double(currentWeekValid.count)
        let previousAvg = previousWeekValid.reduce(0, +) / Double(previousWeekValid.count)
        let change = currentAvg - previousAvg
        
        return WeekComparison(currentWeekAvg: currentAvg, previousWeekAvg: previousAvg, change: change)
    }
    
    // MARK: - Anomalous Days Count
    
    var anomalousDaysCount: Int {
        metrics.filter { $0.isAnomalous }.count
    }
}

