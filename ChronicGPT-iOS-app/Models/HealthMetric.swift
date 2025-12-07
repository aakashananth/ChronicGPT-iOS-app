//
//  HealthMetric.swift
//  ChronicGPT-iOS-app
//
//  Created on 12/6/25.
//

import Foundation

struct HealthMetric: Codable, Identifiable {
    let id: String
    let metricDate: String
    let hrv: Double?
    let restingHr: Double?
    let sleepScore: Double?
    let steps: Double?
    let recoveryIndex: Double?
    let movementIndex: Double?
    let hrvBaseline: Double?
    let rhrBaseline: Double?
    let recoveryBaseline: Double?
    let movementBaseline: Double?
    let stepsBaseline: Double?
    let lowHrvFlag: Bool
    let highRhrFlag: Bool
    let lowSleepFlag: Bool
    let lowRecoveryFlag: Bool
    let lowMovementFlag: Bool
    let lowStepsFlag: Bool
    let isAnomalous: Bool
    let anomalySeverity: Double
    let readinessScore: Double?
    let metadata: String?
    let processedAt: String?
    
    enum CodingKeys: String, CodingKey {
        case metricDate = "metric_date"
        case hrv
        case restingHr = "resting_hr"
        case sleepScore = "sleep_score"
        case steps
        case recoveryIndex = "recovery_index"
        case movementIndex = "movement_index"
        case hrvBaseline = "hrv_baseline"
        case rhrBaseline = "rhr_baseline"
        case recoveryBaseline = "recovery_baseline"
        case movementBaseline = "movement_baseline"
        case stepsBaseline = "steps_baseline"
        case lowHrvFlag = "low_hrv_flag"
        case highRhrFlag = "high_rhr_flag"
        case lowSleepFlag = "low_sleep_flag"
        case lowRecoveryFlag = "low_recovery_flag"
        case lowMovementFlag = "low_movement_flag"
        case lowStepsFlag = "low_steps_flag"
        case isAnomalous = "is_anomalous"
        case anomalySeverity = "anomaly_severity"
        case readinessScore = "readiness_score"
        case metadata = "_metadata"
        case processedAt = "processed_at"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        metricDate = try container.decode(String.self, forKey: .metricDate)
        hrv = HealthMetric.decodeNumber(container: container, key: .hrv)
        restingHr = HealthMetric.decodeNumber(container: container, key: .restingHr)
        sleepScore = HealthMetric.decodeNumber(container: container, key: .sleepScore)
        steps = HealthMetric.decodeNumber(container: container, key: .steps)
        recoveryIndex = HealthMetric.decodeNumber(container: container, key: .recoveryIndex)
        movementIndex = HealthMetric.decodeNumber(container: container, key: .movementIndex)
        hrvBaseline = HealthMetric.decodeNumber(container: container, key: .hrvBaseline)
        rhrBaseline = HealthMetric.decodeNumber(container: container, key: .rhrBaseline)
        recoveryBaseline = HealthMetric.decodeNumber(container: container, key: .recoveryBaseline)
        movementBaseline = HealthMetric.decodeNumber(container: container, key: .movementBaseline)
        stepsBaseline = HealthMetric.decodeNumber(container: container, key: .stepsBaseline)
        lowHrvFlag = try container.decodeIfPresent(Bool.self, forKey: .lowHrvFlag) ?? false
        highRhrFlag = try container.decodeIfPresent(Bool.self, forKey: .highRhrFlag) ?? false
        lowSleepFlag = try container.decodeIfPresent(Bool.self, forKey: .lowSleepFlag) ?? false
        lowRecoveryFlag = try container.decodeIfPresent(Bool.self, forKey: .lowRecoveryFlag) ?? false
        lowMovementFlag = try container.decodeIfPresent(Bool.self, forKey: .lowMovementFlag) ?? false
        lowStepsFlag = try container.decodeIfPresent(Bool.self, forKey: .lowStepsFlag) ?? false
        isAnomalous = try container.decodeIfPresent(Bool.self, forKey: .isAnomalous) ?? false
        anomalySeverity = HealthMetric.decodeNumber(container: container, key: .anomalySeverity) ?? 0.0
        readinessScore = HealthMetric.decodeNumber(container: container, key: .readinessScore)
        metadata = try container.decodeIfPresent(String.self, forKey: .metadata)
        processedAt = try container.decodeIfPresent(String.self, forKey: .processedAt)
        
        id = metricDate
    }

    /// Decode numbers that might arrive as Double, Int, or String ("N/A", "null", etc.)
    private static func decodeNumber(container: KeyedDecodingContainer<CodingKeys>, key: CodingKeys) -> Double? {
        // Try Double
        if let value = try? container.decodeIfPresent(Double.self, forKey: key) {
            return value
        }
        // Try Int
        if let intValue = try? container.decodeIfPresent(Int.self, forKey: key) {
            return Double(intValue)
        }
        // Try String
        if let stringValue = try? container.decodeIfPresent(String.self, forKey: key) {
            let trimmed = stringValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if trimmed.isEmpty || trimmed == "null" || trimmed == "n/a" || trimmed == "na" {
                return nil
            }
            if let parsed = Double(stringValue) {
                return parsed
            }
        }
        return nil
    }
    
    var date: Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: metricDate)
    }
    
    var formattedDate: String {
        guard let date = date else { return metricDate }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d" // no year
        return formatter.string(from: date)
    }
}

struct MetricsResponse: Codable {
    let data: [HealthMetric]
}

