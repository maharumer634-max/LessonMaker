//
//  NetworkLayer.swift
//  LessonMaker
//
//  Created by MacBook Pro on 08/12/2026.
//

import Foundation

enum NetworkError: LocalizedError {
case badURL
case server(String)
var errorDescription: String? {
switch self {
case .badURL: return "Invalid URL"
case .server(let message): return message
}
}
}
final class NetworkLayer {
static let shared = NetworkLayer()
private init() {}
// Simulator: 127.0.0.1 works.
// Real iPhone: use your Mac's IP, e.g. "http://192.168.1.5:8000"
private let baseURL = "http://10.211.55.4/LessonMakerApi/api/"
// GET
func get<T: Decodable>(_ path: String, query: [String: String] = [:]) async
throws -> T {
var components = URLComponents(string: baseURL + path)
if !query.isEmpty {
components?.queryItems = query.map { URLQueryItem(name: $0.key, value:
$0.value) }
}
guard let url = components?.url else { throw NetworkError.badURL }
let data = try await perform(URLRequest(url: url))
return try JSONDecoder().decode(T.self, from: data)
}
// POST / PUT (send a body, get a decoded response)
func send<B: Encodable, T: Decodable>(_ path: String, method: String, body: B)
async throws -> T {
guard let url = URL(string: baseURL + path) else { throw NetworkError.badURL
}
var request = URLRequest(url: url)
request.httpMethod = method
request.setValue("application/json", forHTTPHeaderField: "Content-Type")

request.httpBody = try JSONEncoder().encode(body)
let data = try await perform(request)
return try JSONDecoder().decode(T.self, from: data)
}
// DELETE (no response body)
func delete(_ path: String) async throws {
guard let url = URL(string: baseURL + path) else { throw NetworkError.badURL
}
var request = URLRequest(url: url)
request.httpMethod = "DELETE"
_ = try await perform(request)
}
func lessonImage(id: Int) async throws -> Data {
    guard id > 0, let url = URL(string: baseURL + "Teacher/lessonImage?lessonImageId=\(id)") else {
        throw NetworkError.badURL
    }
    return try await perform(URLRequest(url: url))
}

// One place that sends the request and checks the status code
private func perform(_ request: URLRequest) async throws -> Data {
let (data, response) = try await URLSession.shared.data(for: request)
guard let http = response as? HTTPURLResponse else {
throw NetworkError.server("No response from server")
}
if http.statusCode < 200 || http.statusCode > 299 {
let text = String(data: data, encoding: .utf8) ?? "Unknown error"
throw NetworkError.server("Error \(http.statusCode): \(text)")
}
return data
}
}
