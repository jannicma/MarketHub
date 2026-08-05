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


    init() { }

    init(candle: Candle) {
        self.symbol = candle.symbol
        self.timestamp = candle.timestamp
        self.origin = candle.origin
        self.timeframe = candle.timeframe
        self.open = candle.open
        self.high = candle.high
        self.low = candle.low
        self.close = candle.close
        self.volume = candle.volume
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
