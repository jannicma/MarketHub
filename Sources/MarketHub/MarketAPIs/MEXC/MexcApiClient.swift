import Foundation

final class MexcRestApi: RestApiProtocol, Sendable {
    public let baseURL: URL
    public let urlSession: URLSession

    public init(
        baseURL: URL = URL(string: "https://api.mexc.com")!,
        urlSession: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.urlSession = urlSession
    }

    public func fetchChart(
        symbol: MarketSymbol,
        interval: KlineInterval? = nil,
        start: Date? = nil,
        end: Date? = nil
    ) async throws -> [Candle] {
        let klineRequest = MexcKlineRequest(
            symbol: symbol,
            interval: interval,
            start: start,
            end: end
        )
        let response: MexcKlineResponse = try await request(klineRequest.restRequest)

        return try response.candles(symbol: symbol, interval: interval ?? .min1)
    }
}
