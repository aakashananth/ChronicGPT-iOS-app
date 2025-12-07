//
//  Explanation.swift
//  ChronicGPT-iOS-app
//
//  Created on 12/6/25.
//

import Foundation

struct Explanation: Codable, Identifiable {
    let id: String
    let date: String
    let explanation: String
    let insights: [String]
    let flags: [String]
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Robust date decoding: try 'date', 'timestamp', or default to today
        if let dateString = try? container.decodeIfPresent(String.self, forKey: .date) {
            date = dateString
        } else {
            // If date is missing in the JSON body (common with raw S3 files), default to today
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            date = formatter.string(from: Date())
        }
        
        // Robust explanation decoding: try 'explanation', 'text', 'content'
        if let val = try? container.decodeIfPresent(String.self, forKey: .explanation) {
            explanation = val
        } else if let val = try? container.decodeIfPresent(String.self, forKey: .text) {
            explanation = val
        } else if let val = try? container.decodeIfPresent(String.self, forKey: .content) {
            explanation = val
        } else {
            explanation = "No explanation text available."
        }
        
        // Robust insights decoding: try 'insights', 'summary'
        if let val = try? container.decodeIfPresent([String].self, forKey: .insights) {
            insights = val
        } else if let val = try? container.decodeIfPresent([String].self, forKey: .summary) {
            insights = val
        } else {
            insights = []
        }
        
        // Robust flags decoding: try 'flags', 'anomaly_flags'
        if let val = try? container.decodeIfPresent([String].self, forKey: .flags) {
            flags = val
        } else if let val = try? container.decodeIfPresent([String].self, forKey: .anomalyFlags) {
            flags = val
        } else {
            flags = []
        }
        
        id = date
    }
    
    // Custom encoder to match decoder behavior
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(date, forKey: .date)
        try container.encode(explanation, forKey: .explanation)
        try container.encode(insights, forKey: .insights)
        try container.encode(flags, forKey: .flags)
    }
    
    // Define extended coding keys to support variations
    enum CodingKeys: String, CodingKey {
        case date, timestamp
        case explanation, text, content
        case insights, summary
        case flags, anomalyFlags = "anomaly_flags"
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let dateObj = formatter.date(from: date) else { return date }
        
        let displayFormatter = DateFormatter()
        displayFormatter.dateStyle = .medium
        displayFormatter.timeStyle = .none
        return displayFormatter.string(from: dateObj)
    }
}

