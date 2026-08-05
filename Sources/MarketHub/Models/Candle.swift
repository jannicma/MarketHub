import Fluent
import Vapor

struct Candle: Content {
    var symbol: String
    var timestamp: Date
    var origin: String
    var timeframe: String
    var open: Double
    var high: Double
    var low: Double
    var close: Double
    var volume: Double
}
