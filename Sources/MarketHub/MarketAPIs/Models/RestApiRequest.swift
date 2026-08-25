import Foundation

struct RestApiRequest {
    public let method: RestApiMethod
    public let path: String
    public let queryItems: [URLQueryItem]

    public init(
        method: RestApiMethod = .get,
        path: String,
        queryItems: [URLQueryItem] = []
    ) {
        self.method = method
        self.path = path
        self.queryItems = queryItems
    }
}
