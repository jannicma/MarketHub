import Foundation

@main
struct MockCandleGenerator {
    static func main() {
        var candles: [MockCandle] = []

        let startDate = Date(timeIntervalSince1970: 1767222000)  // 01.01.2026 00:00:00
        let endDate = Date(timeIntervalSince1970: 1767481200)  // 04.01.2026 00:00:00
        let timeframes = ["1h", "4h"]
        let origins = ["MEXC-PERP", "BINANCE-PERP"]
        let symbols = ["BTCUSDC", "ETHUSDC"]

        for symbol in symbols {
            for origin in origins {
                for timeframe in timeframes {
                    var closePrice: Double = Double.random(in: 30_000...120_000)
                    let atr: Double = closePrice / 180

                    var currSimDate = startDate
                    let minutes = timeframe == "1h" ? 60 : 60 * 4
                    while currSimDate <= endDate {
                        let open = closePrice

                        let directionMulti: Double = Double.random(in: 0...100) < 60 ? 1 : -1
                        let closeAtrPct: Double = Double.random(in: 20...80) / 100
                        let close = open + (atr * closeAtrPct * directionMulti)
                        closePrice = close

                        let bodyHigh = max(open, close)
                        let bodyLow = min(open, close)

                        let highAtrPct: Double = Double.random(in: 10...30) / 100
                        let high = bodyHigh + (atr * highAtrPct)

                        let lowAtrPct: Double = Double.random(in: 10...30) / 100
                        let low = bodyLow - (atr * lowAtrPct)

                        let candle = MockCandle(
                            symbol: symbol,
                            timestamp: currSimDate,
                            origin: origin,
                            timeframe: timeframe,
                            open: open,
                            high: high,
                            low: low,
                            close: close,
                            volume: Double.random(in: 10...100)
                        )
                        candles.append(candle)

                        currSimDate.addTimeInterval(TimeInterval(minutes * 60))
                    }
                }
            }
        }


        //Print all Candles
        print("Candles: \(candles.count)\n")
        print("[")
        for candle in candles {
            print("\t\(candle),")
        }
        print("]")

    }
}
