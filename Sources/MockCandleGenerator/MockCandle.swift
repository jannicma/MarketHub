import Foundation

struct MockCandle: CustomStringConvertible {
    var symbol: String
    var timestamp: Date
    var origin: String
    var timeframe: String
    var open: Double
    var high: Double
    var low: Double
    var close: Double
    var volume: Double

    init(
        symbol: String, timestamp: Date, origin: String, timeframe: String, open: Double,
        high: Double, low: Double, close: Double, volume: Double
    ) {
        self.symbol = symbol
        self.timestamp = timestamp
        self.origin = origin
        self.timeframe = timeframe
        self.open = open
        self.high = high
        self.low = low
        self.close = close
        self.volume = volume
    }

    var description: String {
        func format(_ value: Double) -> String {
            String(
                format: "%.3f",
                locale: Locale(identifier: "en_US_POSIX"),
                value
            )
        }

        let timestampSeconds = String(
            format: "%.0f",
            locale: Locale(identifier: "en_US_POSIX"),
            timestamp.timeIntervalSince1970
        )

        return "DatabaseCandle(symbol: \(String(reflecting: symbol)), timestamp: Date(timeIntervalSince1970: \(timestampSeconds)), origin: \(String(reflecting: origin)), timeframe: \(String(reflecting: timeframe)), open: \(format(open)), high: \(format(high)), low: \(format(low)), close: \(format(close)), volume: \(format(volume)))"
    }

}
