@testable import MarketHub
import VaporTesting
import Testing
import Fluent

@Suite("App Tests with DB", .serialized)
struct MarketHubTests {
    private func withApp(_ test: (Application) async throws -> ()) async throws {
        let app = try await Application.make(.testing)
        do {
            try await configure(app)
            try await app.autoMigrate()
            try await test(app)
            try await app.autoRevert()
        } catch {
            try? await app.autoRevert()
            try await app.asyncShutdown()
            throw error
        }
        try await app.asyncShutdown()
    }

    @Test("Getting all MEXC Candles")
    func getAllTodos() async throws {
        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(.GET, "candles", afterResponse: { res async throws in
                #expect(res.status == .ok)
                #expect(
                    res.content.decode([Candle].self).sorted(by: { ($0.timestamp) < ($1.timestamp) })
                    ==
                    sampleCandles.filter({ $0.origin == "MEXC-PERP" })
                        .map { $0.toModel() }
                        .sorted(by: { ($0.timestamp) < ($1.timestamp) })
                )
            })
        }
    }

    //TODO: Other tests for different queries
}

extension DatabaseCandle {
    static var sampleCandles: [DatabaseCandle] {
        [
            DatabaseCandle(symbol: "BTC/USDT", timestamp: Date(), origin: "MEXC-PERP", timeframe: "1m", open: 50000, high: 50100, low: 49900, close: 50050, volume: 100)
        ]
    }
}

extension Candle: Equatable {
    static func == (lhs: Candle, rhs: Candle) -> Bool {
        lhs.symbol == rhs.symbol &&
        lhs.timestamp == rhs.timestamp &&
        lhs.origin == rhs.origin &&
        lhs.timeframe == rhs.timeframe &&
        lhs.open == rhs.open &&
        lhs.high == rhs.high &&
        lhs.low == rhs.low &&
        lhs.close == rhs.close &&
        lhs.volume == rhs.volume
    }
}
