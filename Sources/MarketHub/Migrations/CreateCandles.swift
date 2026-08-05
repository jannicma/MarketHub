import Fluent

struct CreateCandles: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema("candles")
            .id()
            .field("symbol", .string, .required)
            .field("timestamp", .datetime, .required)
            .field("origin", .string, .required)
            .field("timeframe", .string, .required)
            .field("open", .double, .required)
            .field("high", .double, .required)
            .field("low", .double, .required)
            .field("close", .double, .required)
            .field("volume", .double, .required)
            .unique(on: "symbol", "timestamp", "origin", "timeframe")
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("candles").delete()
    }
}
