//
//  APIService.swift
//  ChronicGPT-iOS-app
//
//  Created on 12/6/25.
//

import Foundation

class APIService {
    static let shared = APIService()
    
    // TODO: Replace with your Lambda Function URL
    private let baseURL = "https://fic2zffagdq2n33iaku23xws4i0hgifc.lambda-url.us-east-1.on.aws"
    
    private init() {}
    
    func fetchLatestMetrics(days: Int = 30) async throws -> [HealthMetric] {
        guard let url = URL(string: "\(baseURL)/api/metrics/latest?days=\(days)") else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw APIError.httpError(httpResponse.statusCode)
        }
        
        do {
            let response = try JSONDecoder().decode(MetricsResponse.self, from: data)
            
            // Debug: Log what we received
            let uniqueDates = Set(response.data.map { $0.metricDate }).sorted()
            print("API Response: Received \(response.data.count) metrics")
            print("Unique dates: \(uniqueDates.count)")
            print("Date range: \(uniqueDates.first ?? "N/A") to \(uniqueDates.last ?? "N/A")")
            
            return response.data
        } catch {
            print("Decoding error: \(error)")
            throw APIError.decodingError(error.localizedDescription)
        }
    }
    
    func fetchLatestExplanation() async throws -> Explanation {
        guard let url = URL(string: "\(baseURL)/api/explanations/latest") else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            if httpResponse.statusCode == 404 {
                throw APIError.notFound
            }
            throw APIError.httpError(httpResponse.statusCode)
        }
        
        do {
            // Debug: Print raw response
            if let responseString = String(data: data, encoding: .utf8) {
                print("APIService: Raw /latest response: \(responseString.prefix(500))")
            }
            
            let explanation = try JSONDecoder().decode(Explanation.self, from: data)
            print("APIService: Successfully decoded /latest explanation for date: \(explanation.date)")
            return explanation
        } catch {
            let responseString = String(data: data, encoding: .utf8) ?? "Unable to decode response"
            print("APIService: Decoding error for /latest: \(error)")
            print("APIService: Response body: \(responseString)")
            throw APIError.decodingError(error.localizedDescription)
        }
    }
    
    /// Fetch explanation for a specific date (YYYY-MM-DD)
    func fetchExplanation(for date: String) async throws -> Explanation {
        let urlString = "\(baseURL)/api/explanations/\(date)"
        print("APIService: Fetching explanation from: \(urlString)")
        
        guard let url = URL(string: urlString) else {
            print("APIService: Invalid URL: \(urlString)")
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("APIService: Invalid response type")
            throw APIError.invalidResponse
        }
        
        print("APIService: Response status code: \(httpResponse.statusCode)")
        
        guard (200...299).contains(httpResponse.statusCode) else {
            if httpResponse.statusCode == 404 {
                print("APIService: Explanation not found (404) for date: \(date)")
                throw APIError.notFound
            }
            let responseString = String(data: data, encoding: .utf8) ?? "Unable to decode response"
            print("APIService: HTTP error \(httpResponse.statusCode): \(responseString)")
            throw APIError.httpError(httpResponse.statusCode)
        }
        
        do {
            // Debug: Print raw response
            if let responseString = String(data: data, encoding: .utf8) {
                print("APIService: Raw response for date \(date): \(responseString.prefix(500))")
            }
            
            let explanation = try JSONDecoder().decode(Explanation.self, from: data)
            print("APIService: Successfully decoded explanation for date: \(explanation.date)")
            print("APIService: Explanation text length: \(explanation.explanation.count) characters")
            print("APIService: Insights count: \(explanation.insights.count)")
            print("APIService: Flags count: \(explanation.flags.count)")
            return explanation
        } catch {
            let responseString = String(data: data, encoding: .utf8) ?? "Unable to decode response"
            print("APIService: Decoding error: \(error)")
            print("APIService: Response body: \(responseString)")
            throw APIError.decodingError(error.localizedDescription)
        }
    }
}

enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(Int)
    case decodingError(String)
    case notFound
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .httpError(let code):
            return "HTTP error: \(code)"
        case .decodingError(let message):
            return "Failed to decode response: \(message)"
        case .notFound:
            return "Explanation not found"
        }
    }
}

