//
//  ApiClient.swift
//  LessonMaker
//
//  Services: the ONLY place that talks to the internet.
//  Every Service uses this to call the .NET API with URLSession.
//

import Foundation

// What can go wrong
enum ApiError: LocalizedError {
    case invalidURL
    case noConnection
    case badData
    case server(Int, String)     // status code + text from the server

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The server address is wrong. Check ApiConfig.baseURL."
        case .noConnection:
            return "Cannot reach the server. Is the API running?"
        case .badData:
            return "The answer of the server does not look like what the app expects."
        case .server(let code, let message):
            if message.isEmpty {
                return "The server answered with error \(code)."
            }
            return "Server error \(code): \(message)"
        }
    }
}

// A file that is sent to the server
struct UploadFile {
    var field: String            // name of the form field, e.g. "courseFile"
    var filename: String
    var data: Data
}

@MainActor
final class ApiClient {
    static let shared = ApiClient()
    private init() {}

    // The login token. It is sent with every request (the backend may check it).
    var token = ""

    // MARK: - The requests the app uses

    /// GET and decode the JSON answer into T
    func get<T: Decodable>(_ path: String) async throws -> T {
        let data = try await send("GET", path, nil)
        return try decode(data)
    }
    
    

    /// GET raw bytes (for pictures)
    func getData(_ path: String) async throws -> Data {
        return try await send("GET", path, nil)
    }

    /// POST and decode the JSON answer into T
    func post<T: Decodable, B: Encodable>(_ path: String, body: B) async throws -> T {
        let data = try await send("POST", path, try JSONEncoder().encode(body))
        return try decode(data)
    }

    /// POST when the answer is not needed
    func postVoid<B: Encodable>(_ path: String, body: B) async throws {
        _ = try await send("POST", path, try JSONEncoder().encode(body))
    }

    /// POST without a body (for example "postpone")
    func postEmpty(_ path: String) async throws {
        _ = try await send("POST", path, nil)
    }
    
    func getQuery<T: Decodable>(
        _ path: String,
        query: [String: String]
    ) async throws -> T {

        let data = try await send(
            "GET",
            pathWithQuery(path, query),
            nil
        )

        return try decode(data)
    }

    /// POST with the values in the address, for example  /api/auth/login?email=a@b.com&password=1234
    /// A Web API 2 method like  Login(string email, string password)  reads its values this way.
    func postQuery<T: Decodable>(_ path: String, query: [String: String]) async throws -> T {
        let data = try await send("POST", pathWithQuery(path, query), nil)
        return try decode(data)
    }

    func put<B: Encodable>(_ path: String, body: B) async throws {
        _ = try await send("PUT", path, try JSONEncoder().encode(body))
    }

    func delete(_ path: String) async throws {
        _ = try await send("DELETE", path, nil)
    }

    /// POST a form with text fields and files (multipart/form-data)
    func upload(_ path: String, fields: [String: String], files: [UploadFile]) async throws {
        let boundary = "Boundary-\(UUID().uuidString)"
        var body = Data()

        for (name, value) in fields {
            body.appendText("--\(boundary)\r\n")
            body.appendText("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n")
            body.appendText("\(value)\r\n")
        }

        for file in files {
            body.appendText("--\(boundary)\r\n")
            body.appendText("Content-Disposition: form-data; name=\"\(file.field)\"; filename=\"\(file.filename)\"\r\n")
            body.appendText("Content-Type: application/octet-stream\r\n\r\n")
            body.append(file.data)
            body.appendText("\r\n")
        }
        body.appendText("--\(boundary)--\r\n")

        _ = try await send("POST", path, body, contentType: "multipart/form-data; boundary=\(boundary)")
    }

    /// The text that a Service shows to the user when something fails (nil = nothing to show)
    static func message(for error: Error) -> String? {
        // the screen was closed while the request was running: not an error
        if error is CancellationError {
            return nil
        }
        return error.localizedDescription
    }

    // MARK: - The one function that really sends the request

    private func send(_ method: String, _ path: String, _ body: Data?,
                      contentType: String = "application/json") async throws -> Data {
        guard let url = URL(string: ApiConfig.baseURL + path) else {
            throw ApiError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 20

        if let body = body {
            request.httpBody = body
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        if token != "" {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) == false {
                let message = String(data: data, encoding: .utf8) ?? ""
                throw ApiError.server(http.statusCode, message)
            }
            return data
        } catch let error as ApiError {
            throw error
        } catch {
            if (error as? URLError)?.code == .cancelled {
                throw CancellationError()
            }
            throw ApiError.noConnection
        }
    }

    // "/api/auth/login" + ["email": "a@b.com"]  ->  "/api/auth/login?email=a%40b.com"
    private func pathWithQuery(_ path: String, _ query: [String: String]) -> String {
        var parts: [String] = []
        for (name, value) in query {
            parts.append("\(encodeForAddress(name))=\(encodeForAddress(value))")
        }
        return path + "?" + parts.joined(separator: "&")
    }

    // makes a text safe to be used inside an address (spaces, @, &, + ...)
    private func encodeForAddress(_ text: String) -> String {
        let safe = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return text.addingPercentEncoding(withAllowedCharacters: safe) ?? text
    }

    // turns JSON into a Swift model
    private func decode<T: Decodable>(_ data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            print("Decoding error:", error)
            throw ApiError.badData
        }
    }
}

extension Data {
    // adds a text to the data (used to build the multipart form)
    mutating func appendText(_ text: String) {
        if let bytes = text.data(using: .utf8) {
            append(bytes)
        }
    }
}
