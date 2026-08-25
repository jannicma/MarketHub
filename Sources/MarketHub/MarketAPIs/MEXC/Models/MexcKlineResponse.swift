import Foundation

struct MexcKlineResponse: Decodable {
    public let time: [Int]
    public let open: [Double]
    public let close: [Double]
    public let high: [Double]
    public let low: [Double]
    public let vol: [Double]

    public func candles(symbol: MarketSymbol, interval: KlineInterval) throws -> [Candle] {
        guard [open.count, close.count, high.count, low.count, vol.count].allSatisfy({ $0 == time.count }) else {
            throw RestApiError.invalidResponse
        }

        return time.indices.map { index in
            Candle(
                symbol: symbol.rawValue,
                timestamp: Date(timeIntervalSince1970: TimeInterval(time[index])),
                origin: "MEXC-PERP",
                timeframe: interval.rawValue,
                open: open[index],
                high: high[index],
                low: low[index],
                close: close[index],
                volume: vol[index],
            )
        }
    }
}
