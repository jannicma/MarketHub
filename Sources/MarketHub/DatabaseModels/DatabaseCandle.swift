import Foundation
import Fluent
import struct Foundation.UUID

/// Property wrappers interact poorly with `Sendable` checking, causing a warning for the `@ID` property
/// It is recommended you write your model with sendability checking on and then suppress the warning
/// afterwards with `@unchecked Sendable`.
final class DatabaseCandle: Model, @unchecked Sendable {
    static let schema = "candles"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "symbol")
    var symbol: String

    @Field(key: "timestamp")
    var timestamp: Date

    @Field(key: "origin")
    var origin: String

    @Field(key: "timeframe")
    var timeframe: String

    @Field(key: "open")
    var open: Double

    @Field(key: "high")
    var high: Double

    @Field(key: "low")
    var low: Double

    @Field(key: "close")
    var close: Double

    @Field(key: "volume")
    var volume: Double

    init() {}

    init(symbol: String, timestamp: Date, origin: String, timeframe: String, open: Double, high: Double, low: Double, close: Double, volume: Double) {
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


    convenience init(candle: Candle) {
        self.init(
            symbol: candle.symbol,
            timestamp: candle.timestamp,
            origin: candle.origin,
            timeframe: candle.timeframe,
            open: candle.open,
            high: candle.high,
            low: candle.low,
            close: candle.close,
            volume: candle.volume
        )
    }

    func toModel() -> Candle {
        .init(
            symbol: self.symbol,
            timestamp: self.timestamp,
            origin: self.origin,
            timeframe: self.timeframe,
            open: self.open,
            high: self.high,
            low: self.low,
            close: self.close,
            volume: self.volume
        )
    }
}
