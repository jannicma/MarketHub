import Foundation

struct MexcKlineRequest {
    public let symbol: String
    public let interval: String?
    public let start: Date?
    public let end: Date?

    public init(
        symbol: MarketSymbol,
        interval: KlineInterval? = nil,
        start: Date? = nil,
        end: Date? = nil
    ) {
        self.symbol = symbol.mexcSymbol
        self.interval = interval?.mexcInterval
        self.start = start
        self.end = end
    }

    var restRequest: RestApiRequest {
        RestApiRequest(
            path: "api/v1/contract/kline/\(symbol)",
            queryItems: queryItems
        )
    }

    private var queryItems: [URLQueryItem] {
        var items: [URLQueryItem] = []

        if let interval {
            items.append(URLQueryItem(name: "interval", value: interval))
        }

        if let start {
            items.append(URLQueryItem(name: "start", value: "\(Int(start.timeIntervalSince1970))"))
        }

        if let end {
            items.append(URLQueryItem(name: "end", value: "\(Int(end.timeIntervalSince1970))"))
        }

        return items
    }
}
