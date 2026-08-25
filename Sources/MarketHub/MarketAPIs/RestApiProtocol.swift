import Foundation

protocol RestApiProtocol: Sendable {
    var baseURL: URL { get }
    var urlSession: URLSession { get }
}

extension RestApiProtocol {
    public func request<Response: Decodable>(
        _ apiRequest: RestApiRequest,
        as responseType: Response.Type = Response.self
    ) async throws -> Response {
        let url = try makeURL(for: apiRequest)
        var request = URLRequest(url: url)
        request.httpMethod = apiRequest.method.rawValue

        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw RestApiError.invalidResponse
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            throw RestApiError.httpStatus(httpResponse.statusCode)
        }

        let apiResponse = try JSONDecoder().decode(RestApiResponse<Response>.self, from: data)
        guard apiResponse.success else {
            throw RestApiError.api(code: apiResponse.code, message: apiResponse.message)
        }

        guard let payload = apiResponse.data else {
            throw RestApiError.missingData
        }

        return payload
    }

    private func makeURL(for request: RestApiRequest) throws -> URL {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw RestApiError.invalidURL
        }

        let basePath = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let requestPath = request.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let path = [basePath, requestPath]
            .filter { !$0.isEmpty }
            .joined(separator: "/")
        components.path = "/" + path
        components.queryItems = request.queryItems.isEmpty ? nil : request.queryItems

        guard let url = components.url else {
            throw RestApiError.invalidURL
        }

        return url
    }
}
