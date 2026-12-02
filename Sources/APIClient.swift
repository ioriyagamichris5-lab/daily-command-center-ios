import Foundation

enum APIError: LocalizedError {
    case badURL
    case unauthorized
    case server(String)
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .badURL:
            return "That server address doesn't look right."
        case .unauthorized:
            return "Unauthorized. Check the access token in Settings."
        case .server(let message):
            return message
        case .transport(let error):
            return error.localizedDescription
        }
    }
}

struct APIClient {
    var baseURL: URL
    var token: String

    init(address: String, token: String) throws {
        var trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { throw APIError.badURL }
        if !trimmed.lowercased().hasPrefix("http://") && !trimmed.lowercased().hasPrefix("https://") {
            trimmed = "http://" + trimmed
        }
        // The base address is just host[:port]. Drop any query or fragment -
        // a pasted "?token=..." is pulled out separately by the settings screen.
        if let cut = trimmed.range(of: "?") { trimmed = String(trimmed[..<cut.lowerBound]) }
        if let cut = trimmed.range(of: "#") { trimmed = String(trimmed[..<cut.lowerBound]) }
        while trimmed.hasSuffix("/") { trimmed.removeLast() }
        guard let url = URL(string: trimmed), url.host != nil else { throw APIError.badURL }
        self.baseURL = url
        self.token = token.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func url(_ path: String) throws -> URL {
        guard let url = URL(string: baseURL.absoluteString + "/" + path) else {
            throw APIError.badURL
        }
        return url
    }

    private func request(_ path: String, method: String = "GET", body: [String: Any]? = nil) async throws -> Data {
        var req = URLRequest(url: try url(path))
        req.httpMethod = method
        req.timeoutInterval = 15
        req.cachePolicy = .reloadIgnoringLocalCacheData
        if !token.isEmpty {
            req.setValue(token, forHTTPHeaderField: "X-Access-Token")
        }
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: req)
        } catch {
            throw APIError.transport(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError.server("No response from the server.")
        }
        if http.statusCode == 401 {
            throw APIError.unauthorized
        }
        if !(200..<300).contains(http.statusCode) {
            var message = "HTTP \(http.statusCode)"
            if let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let serverMessage = payload["error"] as? String {
                message = serverMessage
            }
            throw APIError.server(message)
        }
        return data
    }

    private func decode<T: Decodable>(_ data: Data) throws -> T {
        try JSONDecoder().decode(T.self, from: data)
    }

    func fetchState() async throws -> StateResponse {
        try decode(try await request("api/state"))
    }

    func toggle(id: String, done: Bool) async throws -> ActionResponse {
        try decode(try await request("api/toggle", method: "POST", body: ["id": id, "done": done]))
    }

    func markMissed(id: String) async throws -> ActionResponse {
        try decode(try await request("api/miss", method: "POST", body: ["id": id]))
    }

    func runChecker() async throws -> ActionResponse {
        try decode(try await request("api/check", method: "POST", body: [:]))
    }

    func refreshPrayerTimes() async throws -> ActionResponse {
        try decode(try await request("api/refresh-prayers", method: "POST", body: [:]))
    }

    func undoMoves() async throws -> ActionResponse {
        try decode(try await request("api/reset-moves", method: "POST", body: [:]))
    }

    func saveNotes(_ notes: String) async throws {
        _ = try await request("api/notes", method: "POST", body: ["notes": notes])
    }
}
