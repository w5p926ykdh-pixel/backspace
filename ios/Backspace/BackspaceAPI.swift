import Foundation

enum BackspaceAPIError: LocalizedError {
    case invalidAddress
    case invalidResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidAddress: return "Enter a valid server address."
        case .invalidResponse: return "The server returned an unexpected response."
        case .server(let message): return message
        }
    }
}

private struct MessageResponse: Decodable {
    let message: BackspaceMessage
}

final class BackspaceAPI {
    let baseURL: URL
    var token: String?

    init(address: String, token: String? = nil) throws {
        let value = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var parts = URLComponents(string: value) else { throw BackspaceAPIError.invalidAddress }
        if parts.scheme == nil { parts.scheme = "https" }
        guard (parts.scheme == "https" || parts.scheme == "http"),
              parts.host?.contains(".") == true || parts.host == "localhost",
              let url = parts.url else { throw BackspaceAPIError.invalidAddress }
        self.baseURL = url
        self.token = token
    }

    func login(username: String, password: String) async throws -> BackspaceAuthResponse {
        try await request("/api/auth/login", method: "POST", body: ["username": username, "password": password], authenticated: false)
    }

    func spaces() async throws -> [BackspaceSpace] {
        let response: BackspaceSpacesResponse = try await request("/api/spaces")
        return response.spaces
    }

    func space(_ id: String) async throws -> BackspaceSpaceDetailResponse {
        try await request("/api/spaces/\(id)")
    }

    func messages(channelID: String) async throws -> [BackspaceMessage] {
        try await request("/api/channels/\(channelID)/messages?limit=50")
    }

    func sendMessage(channelID: String, content: String) async throws -> BackspaceMessage {
        let response: MessageResponse = try await request("/api/channels/\(channelID)/messages", method: "POST", body: ["content": content])
        return response.message
    }

    private func request<T: Decodable>(
        _ path: String,
        method: String = "GET",
        body: [String: String]? = nil,
        authenticated: Bool = true
    ) async throws -> T {
        let url = baseURL.appending(path: path)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        if authenticated, let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw BackspaceAPIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let payload = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            throw BackspaceAPIError.server(payload?["error"] as? String ?? "Server error (\(http.statusCode)).")
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw BackspaceAPIError.invalidResponse
        }
    }
}
