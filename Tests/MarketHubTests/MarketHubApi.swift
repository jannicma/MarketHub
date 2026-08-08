import Fluent
import Testing
import VaporTesting

@testable import MarketHub

@Suite("App Tests with DB", .serialized)
struct MarketHubTests {
    private func withApp(_ test: (Application) async throws -> Void) async throws {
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
    func getAllMexcCandles() async throws {
        let symbol = "BTCUSDC"
        let timeframe = "1h"
        let origin = "BINANCE-PERP"

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .GET,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)&origin=\(origin)",
                afterResponse: { res async throws in
                    #expect(res.status == .ok)
                    let candles = try res.content.decode([Candle].self).sorted(by: {
                        ($0.timestamp) < ($1.timestamp)
                    })
                    let expectedCandles = sampleCandles.filter({
                        $0.symbol == symbol && $0.timeframe == timeframe && $0.origin == origin
                    })
                    .map { $0.toModel() }
                    .sorted(by: { ($0.timestamp) < ($1.timestamp) })
                    #expect(candles == expectedCandles)
                })
        }
    }

    @Test("All from Start date")
    func getAllFromStartDate() async throws {
        let symbol = "BTCUSDC"
        let timeframe = "1h"
        let startDate = Date(timeIntervalSince1970: 1_767_265_200)  //01.01.2026 12:00:00

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .GET,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)&start=\(startDate.timeIntervalSince1970)",
                afterResponse: { res async throws in
                    #expect(res.status == .ok)
                    let candles = try res.content.decode([Candle].self).sorted(by: {
                        ($0.timestamp) < ($1.timestamp)
                    })
                    let expectedCandles = sampleCandles.filter({
                        $0.symbol == symbol && $0.timeframe == timeframe
                            && $0.timestamp >= startDate && $0.origin == "MEXC-PERP"
                    })
                    .map { $0.toModel() }
                    .sorted(by: { $0.timestamp < $1.timestamp })

                    #expect(candles == expectedCandles)
                }
            )
        }
    }

    @Test("All until End date")
    func getAllUntilEndDate() async throws {
        let symbol = "BTCUSDC"
        let timeframe = "1h"
        let endDate = Date(timeIntervalSince1970: 1_767_438_000)  //03.01.2026 12:00:00

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .GET,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)&end=\(endDate.timeIntervalSince1970)",
                afterResponse: { res async throws in
                    #expect(res.status == .ok)
                    let candles = try res.content.decode([Candle].self).sorted(by: {
                        ($0.timestamp) < ($1.timestamp)
                    })
                    let expectedCandles = sampleCandles.filter({
                        $0.symbol == symbol && $0.timeframe == timeframe && $0.timestamp <= endDate
                            && $0.origin == "MEXC-PERP"
                    })
                    .map { $0.toModel() }
                    .sorted(by: { $0.timestamp < $1.timestamp })

                    #expect(candles == expectedCandles)
                }
            )
        }
    }

    @Test("All from Start Date with Limit")
    func getAllFromStartDateWithLimit() async throws {
        let symbol = "ETHUSDC"
        let timeframe = "4h"
        let startDate = Date(timeIntervalSince1970: 1_767_265_200)  //01.01.2026 12:00:00
        let limit = 3

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .GET,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)&start=\(startDate.timeIntervalSince1970)&limit=\(limit)",
                afterResponse: { res async throws in
                    #expect(res.status == .ok)
                    let candles = try res.content.decode([Candle].self).sorted(by: {
                        ($0.timestamp) < ($1.timestamp)
                    })
                    let expectedCandles: [Candle] = sampleCandles.filter({
                        $0.symbol == symbol && $0.timeframe == timeframe
                            && $0.timestamp >= startDate && $0.origin == "MEXC-PERP"
                    })
                    .map { $0.toModel() }
                    .sorted(by: { $0.timestamp < $1.timestamp })
                    .prefix(limit)
                    .map { $0 }

                    #expect(candles == expectedCandles)
                }
            )
        }
    }

    @Test("All until End Date with Limit")
    func getAllUntilEndDateWithLimit() async throws {
        let symbol = "ETHUSDC"
        let timeframe = "4h"
        let endDate = Date(timeIntervalSince1970: 1_767_438_000)  //03.01.2026 12:00:00
        let limit = 3

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .GET,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)&end=\(endDate.timeIntervalSince1970)&limit=\(limit)",
                afterResponse: { res async throws in
                    #expect(res.status == .ok)
                    let candles = try res.content.decode([Candle].self).sorted(by: {
                        ($0.timestamp) < ($1.timestamp)
                    })
                    let expectedCandles: [Candle] = sampleCandles.filter({
                        $0.symbol == symbol && $0.timeframe == timeframe && $0.timestamp <= endDate
                            && $0.origin == "MEXC-PERP"
                    })
                    .map { $0.toModel() }
                    .sorted(by: { $0.timestamp < $1.timestamp })
                    .suffix(limit)
                    .map { $0 }

                    #expect(candles == expectedCandles)
                }
            )
        }
    }

    @Test("All until Limit")
    func getAllUntilLimit() async throws {
        let symbol = "ETHUSDC"
        let timeframe = "4h"
        let limit = 3

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .GET,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)&limit=\(limit)",
                afterResponse: { res async throws in
                    #expect(res.status == .ok)
                    let candles = try res.content.decode([Candle].self).sorted(by: {
                        ($0.timestamp) < ($1.timestamp)
                    })
                    let expectedCandles: [Candle] = sampleCandles.filter({
                        $0.symbol == symbol && $0.timeframe == timeframe && $0.origin == "MEXC-PERP"
                    })
                    .map { $0.toModel() }
                    .sorted(by: { $0.timestamp < $1.timestamp })
                    .suffix(limit)
                    .map { $0 }

                    #expect(candles == expectedCandles)
                }
            )
        }
    }

    @Test("All Start to End Date")
    func getAllStartToEndDate() async throws {
        let symbol = "ETHUSDC"
        let timeframe = "4h"
        let startDate = Date(timeIntervalSince1970: 1_767_265_200)  //01.01.2026 12:00:00
        let endDate = Date(timeIntervalSince1970: 1_767_438_000)  //03.01.2026 12:00:00

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .GET,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)&start=\(startDate.timeIntervalSince1970)&end=\(endDate.timeIntervalSince1970)",
                afterResponse: { res async throws in
                    #expect(res.status == .ok)
                    let candles = try res.content.decode([Candle].self).sorted(by: {
                        ($0.timestamp) < ($1.timestamp)
                    })
                    let expectedCandles: [Candle] = sampleCandles.filter({
                        $0.symbol == symbol && $0.timeframe == timeframe
                            && $0.timestamp >= startDate && $0.timestamp <= endDate
                            && $0.origin == "MEXC-PERP"
                    })
                    .map { $0.toModel() }
                    .sorted(by: { $0.timestamp < $1.timestamp })

                    #expect(candles == expectedCandles)
                }
            )
        }
    }

    @Test("Error when start, end, limit is set")
    func getStartEndLimit() async throws {
        let symbol = "BTCUSDC"
        let timeframe = "1h"
        let startDate = Date(timeIntervalSince1970: 1_767_265_200)  //01.01.2026 12:00:00
        let endDate = Date(timeIntervalSince1970: 1_767_438_000)  //03.01.2026 12:00:00
        let limit = 3

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .GET,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)&start=\(startDate.timeIntervalSince1970)&end=\(endDate.timeIntervalSince1970)&limit=\(limit)",
                afterResponse: { res async throws in
                    #expect(res.status == .badRequest)
                }
            )
        }
    }

    @Test("Error when no Symbol")
    func getWithoutSymbol() async throws {
        let symbol = ""
        let timeframe = "1h"

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .GET,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)",
                afterResponse: { res async throws in
                    #expect(res.status == .badRequest)
                }
            )
        }
    }

    @Test("Error when no Timeframe")
    func getWithoutTimeframe() async throws {
        let symbol = "BTCUSDT"
        let timeframe = ""

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .GET,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)",
                afterResponse: { res async throws in
                    #expect(res.status == .badRequest)
                }
            )
        }
    }

    @Test("Error false HTTP Method")
    func testPostFalseMethod() async throws {
        let symbol = "BTCUSDT"
        let timeframe = "1h"

        try await withApp { app in
            let sampleCandles = DatabaseCandle.sampleCandles
            try await sampleCandles.create(on: app.db)

            try await app.testing().test(
                .POST,
                "candles?symbol=\(symbol)&timeframe=\(timeframe)",
                afterResponse: { res async throws in
                    #expect(res.status == .notFound)
                }
            )
        }
    }
}

extension Candle: Equatable {
    static func == (lhs: Candle, rhs: Candle) -> Bool {
        lhs.symbol == rhs.symbol && lhs.timestamp == rhs.timestamp && lhs.origin == rhs.origin
            && lhs.timeframe == rhs.timeframe && lhs.open == rhs.open && lhs.high == rhs.high
            && lhs.low == rhs.low && lhs.close == rhs.close && lhs.volume == rhs.volume
    }
}

extension DatabaseCandle {
    static var sampleCandles: [DatabaseCandle] {
        [
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_222_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 33512.857, high: 33704.378,
                low: 33488.669, close: 33654.280, volume: 50.470),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_225_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 33654.280, high: 33826.297,
                low: 33626.772, close: 33783.681, volume: 88.203),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_229_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 33783.681, high: 33917.857,
                low: 33754.382, close: 33864.622, volume: 42.516),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_232_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 33864.622, high: 34005.039,
                low: 33817.318, close: 33982.670, volume: 30.306),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_236_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 33982.670, high: 34136.375,
                low: 33945.468, close: 34087.280, volume: 79.859),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_240_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 34087.280, high: 34192.216,
                low: 34065.816, close: 34149.050, volume: 98.855),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_243_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 34149.050, high: 34334.831,
                low: 34116.498, close: 34297.594, volume: 67.196),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_247_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 34297.594, high: 34377.429,
                low: 34278.201, close: 34340.312, volume: 69.364),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_250_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 34340.312, high: 34395.199,
                low: 34143.301, close: 34193.302, volume: 57.845),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_254_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 34193.302, high: 34226.390,
                low: 34052.485, close: 34074.271, volume: 49.137),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_258_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 34074.271, high: 34201.269,
                low: 34046.869, close: 34152.649, volume: 80.237),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_261_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 34152.649, high: 34195.768,
                low: 33990.474, close: 34033.223, volume: 86.426),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_265_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 34033.223, high: 34223.004,
                low: 34010.101, close: 34167.486, volume: 20.468),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_268_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 34167.486, high: 34313.358,
                low: 34118.180, close: 34268.733, volume: 90.787),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_272_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 34268.733, high: 34322.014,
                low: 34082.185, close: 34130.791, volume: 22.421),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_276_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 34130.791, high: 34169.632,
                low: 34025.359, close: 34078.269, volume: 97.997),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_279_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 34078.269, high: 34220.506,
                low: 34030.069, close: 34175.521, volume: 56.762),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_283_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 34175.521, high: 34261.124,
                low: 34139.664, close: 34232.164, volume: 71.538),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_286_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 34232.164, high: 34405.844,
                low: 34189.342, close: 34353.310, volume: 55.577),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_290_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 34353.310, high: 34382.318,
                low: 34232.823, close: 34252.279, volume: 74.384),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_294_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 34252.279, high: 34433.755,
                low: 34223.880, close: 34379.794, volume: 45.431),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_297_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 34379.794, high: 34529.802,
                low: 34341.969, close: 34499.906, volume: 80.859),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_301_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 34499.906, high: 34549.964,
                low: 34381.663, close: 34409.776, volume: 55.485),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_304_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 34409.776, high: 34556.480,
                low: 34354.852, close: 34515.853, volume: 70.077),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_308_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 34515.853, high: 34674.904,
                low: 34490.477, close: 34623.615, volume: 84.235),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_312_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 34623.615, high: 34715.514,
                low: 34572.316, close: 34690.052, volume: 25.021),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_315_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 34690.052, high: 34847.870,
                low: 34669.187, close: 34803.987, volume: 65.297),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_319_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 34803.987, high: 34837.988,
                low: 34676.970, close: 34713.584, volume: 41.298),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_322_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 34713.584, high: 34819.172,
                low: 34661.186, close: 34781.622, volume: 35.569),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_326_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 34781.622, high: 34906.084,
                low: 34745.815, close: 34885.500, volume: 86.332),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_330_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 34885.500, high: 34929.321,
                low: 34810.884, close: 34841.636, volume: 36.287),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_333_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 34841.636, high: 34863.883,
                low: 34773.728, close: 34798.116, volume: 43.393),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_337_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 34798.116, high: 34962.559,
                low: 34764.828, close: 34927.870, volume: 85.999),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_340_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 34927.870, high: 35043.169,
                low: 34897.284, close: 35001.438, volume: 10.373),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_344_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 35001.438, high: 35163.124,
                low: 34977.519, close: 35135.819, volume: 75.052),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_348_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 35135.819, high: 35219.096,
                low: 35093.821, close: 35176.554, volume: 52.351),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_351_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 35176.554, high: 35348.392,
                low: 35122.583, close: 35321.428, volume: 50.653),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_355_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 35321.428, high: 35404.580,
                low: 35270.639, close: 35366.314, volume: 40.703),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_358_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 35366.314, high: 35528.704,
                low: 35344.386, close: 35486.679, volume: 71.047),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_362_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 35486.679, high: 35629.274,
                low: 35466.312, close: 35574.202, volume: 87.193),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_366_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 35574.202, high: 35622.519,
                low: 35418.627, close: 35447.446, volume: 33.770),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_369_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 35447.446, high: 35470.176,
                low: 35326.807, close: 35376.846, volume: 56.782),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_373_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 35376.846, high: 35505.726,
                low: 35332.859, close: 35452.356, volume: 50.394),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_376_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 35452.356, high: 35525.020,
                low: 35398.334, close: 35500.023, volume: 83.250),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_380_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 35500.023, high: 35675.422,
                low: 35464.626, close: 35627.096, volume: 59.839),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_384_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 35627.096, high: 35714.583,
                low: 35597.468, close: 35681.754, volume: 55.498),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_387_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 35681.754, high: 35853.616,
                low: 35658.612, close: 35810.278, volume: 61.269),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_391_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 35810.278, high: 35870.817,
                low: 35773.834, close: 35852.142, volume: 91.128),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_394_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 35852.142, high: 35962.740,
                low: 35797.058, close: 35912.673, volume: 32.852),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_398_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 35912.673, high: 36064.722,
                low: 35877.347, close: 36035.392, volume: 63.795),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_402_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 36035.392, high: 36179.844,
                low: 35984.560, close: 36129.616, volume: 17.487),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_405_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 36129.616, high: 36161.479,
                low: 36006.452, close: 36060.291, volume: 68.458),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_409_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 36060.291, high: 36164.709,
                low: 36018.483, close: 36121.231, volume: 15.816),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_412_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 36121.231, high: 36212.693,
                low: 36088.084, close: 36174.325, volume: 40.384),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_416_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 36174.325, high: 36306.364,
                low: 36120.724, close: 36269.143, volume: 44.048),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_420_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 36269.143, high: 36361.251,
                low: 36233.899, close: 36332.265, volume: 68.958),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_423_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 36332.265, high: 36528.361,
                low: 36287.184, close: 36478.685, volume: 66.304),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_427_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 36478.685, high: 36523.105,
                low: 36324.629, close: 36373.213, volume: 47.433),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_430_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 36373.213, high: 36508.281,
                low: 36329.746, close: 36474.940, volume: 85.324),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_434_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 36474.940, high: 36650.588,
                low: 36437.437, close: 36597.484, volume: 88.998),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_438_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 36597.484, high: 36638.498,
                low: 36489.499, close: 36515.987, volume: 72.938),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_441_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 36515.987, high: 36609.344,
                low: 36461.011, close: 36582.895, volume: 27.533),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_445_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 36582.895, high: 36726.514,
                low: 36562.362, close: 36698.289, volume: 16.748),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_448_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 36698.289, high: 36744.486,
                low: 36613.648, close: 36641.229, volume: 61.107),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_452_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 36641.229, high: 36667.148,
                low: 36479.535, close: 36507.093, volume: 62.553),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_456_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 36507.093, high: 36582.191,
                low: 36482.308, close: 36544.894, volume: 33.221),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_459_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 36544.894, high: 36644.363,
                low: 36511.854, close: 36605.618, volume: 58.907),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_463_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 36605.618, high: 36639.777,
                low: 36508.628, close: 36532.074, volume: 30.524),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_466_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 36532.074, high: 36709.420,
                low: 36486.649, close: 36678.866, volume: 99.332),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_470_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 36678.866, high: 36726.819,
                low: 36499.135, close: 36533.963, volume: 51.758),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_474_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 36533.963, high: 36712.605,
                low: 36508.672, close: 36682.510, volume: 20.098),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_477_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 36682.510, high: 36706.347,
                low: 36605.697, close: 36636.049, volume: 83.665),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_481_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 36636.049, high: 36718.694,
                low: 36597.667, close: 36679.060, volume: 73.860),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_222_000),
                origin: "MEXC-PERP", timeframe: "4h", open: 111587.972, high: 112070.667,
                low: 111486.924, close: 111978.098, volume: 14.221),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_236_400),
                origin: "MEXC-PERP", timeframe: "4h", open: 111978.098, high: 112566.813,
                low: 111887.289, close: 112431.325, volume: 92.364),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_250_800),
                origin: "MEXC-PERP", timeframe: "4h", open: 112431.325, high: 112967.115,
                low: 112312.498, close: 112863.445, volume: 55.538),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_265_200),
                origin: "MEXC-PERP", timeframe: "4h", open: 112863.445, high: 113011.432,
                low: 112527.159, close: 112674.653, volume: 54.894),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_279_600),
                origin: "MEXC-PERP", timeframe: "4h", open: 112674.653, high: 112944.940,
                low: 112608.678, close: 112847.561, volume: 29.927),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_294_000),
                origin: "MEXC-PERP", timeframe: "4h", open: 112847.561, high: 113292.186,
                low: 112745.466, close: 113218.659, volume: 83.803),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_308_400),
                origin: "MEXC-PERP", timeframe: "4h", open: 113218.659, high: 113576.466,
                low: 113052.702, close: 113448.057, volume: 87.102),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_322_800),
                origin: "MEXC-PERP", timeframe: "4h", open: 113448.057, high: 113960.196,
                low: 113263.674, close: 113837.961, volume: 37.217),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_337_200),
                origin: "MEXC-PERP", timeframe: "4h", open: 113837.961, high: 113907.176,
                low: 113477.327, close: 113547.337, volume: 50.958),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_351_600),
                origin: "MEXC-PERP", timeframe: "4h", open: 113547.337, high: 113615.139,
                low: 112920.374, close: 113083.320, volume: 64.968),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_366_000),
                origin: "MEXC-PERP", timeframe: "4h", open: 113083.320, high: 113536.955,
                low: 113011.360, close: 113376.880, volume: 19.625),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_380_400),
                origin: "MEXC-PERP", timeframe: "4h", open: 113376.880, high: 113475.250,
                low: 112907.172, close: 113042.127, volume: 77.925),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_394_800),
                origin: "MEXC-PERP", timeframe: "4h", open: 113042.127, high: 113676.845,
                low: 112903.366, close: 113535.191, volume: 49.675),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_409_200),
                origin: "MEXC-PERP", timeframe: "4h", open: 113535.191, high: 113654.211,
                low: 113139.165, close: 113260.090, volume: 59.371),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_423_600),
                origin: "MEXC-PERP", timeframe: "4h", open: 113260.090, high: 113556.812,
                low: 113157.685, close: 113483.973, volume: 88.683),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_438_000),
                origin: "MEXC-PERP", timeframe: "4h", open: 113483.973, high: 113810.180,
                low: 113342.914, close: 113685.403, volume: 40.428),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_452_400),
                origin: "MEXC-PERP", timeframe: "4h", open: 113685.403, high: 114109.367,
                low: 113541.247, close: 114031.186, volume: 19.895),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_466_800),
                origin: "MEXC-PERP", timeframe: "4h", open: 114031.186, high: 114207.281,
                low: 113723.672, close: 113843.661, volume: 32.857),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_481_200),
                origin: "MEXC-PERP", timeframe: "4h", open: 113843.661, high: 114174.267,
                low: 113765.295, close: 114043.420, volume: 74.998),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_222_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 38855.051, high: 39018.805,
                low: 38790.922, close: 38955.818, volume: 78.209),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_225_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 38955.818, high: 38990.788,
                low: 38867.098, close: 38892.761, volume: 25.154),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_229_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 38892.761, high: 39077.377,
                low: 38829.126, close: 39018.437, volume: 37.616),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_232_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39018.437, high: 39043.566,
                low: 38892.205, close: 38940.995, volume: 55.425),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_236_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 38940.995, high: 38970.349,
                low: 38855.726, close: 38884.372, volume: 97.478),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_240_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 38884.372, high: 38919.695,
                low: 38717.524, close: 38748.691, volume: 39.127),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_243_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 38748.691, high: 38934.259,
                low: 38720.886, close: 38912.657, volume: 15.000),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_247_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 38912.657, high: 39094.135,
                low: 38874.067, close: 39058.832, volume: 15.489),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_250_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39058.832, high: 39280.642,
                low: 39021.324, close: 39215.957, volume: 19.501),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_254_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39215.957, high: 39425.710,
                low: 39156.348, close: 39380.069, volume: 31.977),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_258_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39380.069, high: 39470.808,
                low: 39344.007, close: 39431.273, volume: 45.964),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_261_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39431.273, high: 39455.866,
                low: 39306.431, close: 39363.561, volume: 69.074),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_265_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39363.561, high: 39485.944,
                low: 39320.487, close: 39423.658, volume: 36.355),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_268_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39423.658, high: 39612.028,
                low: 39368.322, close: 39580.866, volume: 39.938),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_272_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39580.866, high: 39746.314,
                low: 39516.701, close: 39705.657, volume: 65.232),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_276_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39705.657, high: 39737.342,
                low: 39577.597, close: 39625.556, volume: 47.944),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_279_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39625.556, high: 39657.533,
                low: 39489.499, close: 39515.142, volume: 70.119),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_283_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39515.142, high: 39566.440,
                low: 39397.947, close: 39442.236, volume: 54.415),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_286_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39442.236, high: 39484.739,
                low: 39254.765, close: 39286.720, volume: 16.399),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_290_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39286.720, high: 39400.307,
                low: 39233.267, close: 39346.513, volume: 20.472),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_294_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39346.513, high: 39497.832,
                low: 39321.925, close: 39458.546, volume: 36.991),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_297_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39458.546, high: 39568.137,
                low: 39414.171, close: 39503.617, volume: 76.451),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_301_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39503.617, high: 39559.986,
                low: 39341.112, close: 39367.926, volume: 44.131),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_304_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39367.926, high: 39492.105,
                low: 39335.252, close: 39437.283, volume: 38.381),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_308_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39437.283, high: 39489.849,
                low: 39272.053, close: 39319.037, volume: 88.273),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_312_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39319.037, high: 39440.121,
                low: 39292.291, close: 39376.005, volume: 85.819),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_315_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39376.005, high: 39529.593,
                low: 39334.053, close: 39468.301, volume: 13.058),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_319_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39468.301, high: 39601.322,
                low: 39417.392, close: 39556.867, volume: 87.274),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_322_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39556.867, high: 39668.530,
                low: 39532.988, close: 39640.531, volume: 41.760),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_326_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39640.531, high: 39769.924,
                low: 39592.361, close: 39748.106, volume: 77.612),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_330_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39748.106, high: 39907.550,
                low: 39693.104, close: 39864.039, volume: 19.203),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_333_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39864.039, high: 39959.717,
                low: 39818.502, close: 39908.005, volume: 98.006),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_337_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39908.005, high: 39941.391,
                low: 39773.779, close: 39826.890, volume: 77.637),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_340_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39826.890, high: 39876.393,
                low: 39617.274, close: 39680.753, volume: 16.598),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_344_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39680.753, high: 39899.816,
                low: 39624.170, close: 39852.688, volume: 59.986),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_348_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39852.688, high: 39913.485,
                low: 39775.829, close: 39799.296, volume: 96.160),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_351_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39799.296, high: 39843.001,
                low: 39666.679, close: 39690.561, volume: 63.657),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_355_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39690.561, high: 39754.359,
                low: 39511.251, close: 39567.995, volume: 23.230),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_358_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39567.995, high: 39619.108,
                low: 39421.636, close: 39471.612, volume: 73.121),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_362_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39471.612, high: 39686.291,
                low: 39447.036, close: 39627.114, volume: 57.962),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_366_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39627.114, high: 39672.003,
                low: 39461.342, close: 39504.743, volume: 53.958),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_369_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39504.743, high: 39677.525,
                low: 39474.228, close: 39633.539, volume: 36.831),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_373_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39633.539, high: 39821.413,
                low: 39606.916, close: 39796.313, volume: 70.724),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_376_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39796.313, high: 39883.305,
                low: 39736.141, close: 39856.498, volume: 21.985),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_380_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39856.498, high: 39975.682,
                low: 39829.174, close: 39913.448, volume: 57.445),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_384_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39913.448, high: 39960.773,
                low: 39717.855, close: 39750.558, volume: 80.720),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_387_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39750.558, high: 39797.167,
                low: 39584.311, close: 39646.870, volume: 19.670),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_391_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39646.870, high: 39780.960,
                low: 39621.162, close: 39743.890, volume: 96.226),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_394_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39743.890, high: 39924.048,
                low: 39681.579, close: 39859.447, volume: 59.492),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_398_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39859.447, high: 39886.654,
                low: 39735.190, close: 39795.327, volume: 77.982),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_402_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39795.327, high: 39890.322,
                low: 39760.497, close: 39855.121, volume: 47.484),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_405_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39855.121, high: 39958.394,
                low: 39826.320, close: 39929.463, volume: 75.282),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_409_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 39929.463, high: 40142.805,
                low: 39872.433, close: 40098.850, volume: 13.321),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_412_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40098.850, high: 40152.207,
                low: 40011.361, close: 40033.776, volume: 90.927),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_416_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40033.776, high: 40133.761,
                low: 40004.038, close: 40101.659, volume: 47.730),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_420_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40101.659, high: 40284.431,
                low: 40071.608, close: 40257.312, volume: 86.456),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_423_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40257.312, high: 40372.141,
                low: 40209.206, close: 40331.781, volume: 93.317),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_427_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40331.781, high: 40499.774,
                low: 40308.361, close: 40435.129, volume: 88.361),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_430_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40435.129, high: 40477.638,
                low: 40243.687, close: 40289.522, volume: 23.246),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_434_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40289.522, high: 40384.110,
                low: 40230.242, close: 40355.446, volume: 17.285),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_438_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40355.446, high: 40378.590,
                low: 40233.170, close: 40270.615, volume: 82.675),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_441_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40270.615, high: 40442.953,
                low: 40212.704, close: 40418.690, volume: 30.950),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_445_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40418.690, high: 40494.629,
                low: 40374.089, close: 40471.621, volume: 57.359),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_448_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40471.621, high: 40496.919,
                low: 40313.438, close: 40358.750, volume: 87.035),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_452_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40358.750, high: 40413.456,
                low: 40170.960, close: 40223.439, volume: 60.236),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_456_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40223.439, high: 40361.415,
                low: 40191.634, close: 40301.532, volume: 70.692),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_459_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40301.532, high: 40508.753,
                low: 40279.544, close: 40466.338, volume: 51.397),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_463_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40466.338, high: 40675.371,
                low: 40423.122, close: 40625.207, volume: 52.361),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_466_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40625.207, high: 40668.334,
                low: 40428.419, close: 40456.909, volume: 44.254),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_470_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40456.909, high: 40614.509,
                low: 40394.950, close: 40587.873, volume: 14.977),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_474_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40587.873, high: 40722.762,
                low: 40549.932, close: 40667.009, volume: 37.047),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_477_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40667.009, high: 40832.876,
                low: 40612.543, close: 40801.948, volume: 67.384),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_481_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 40801.948, high: 40888.449,
                low: 40761.826, close: 40847.396, volume: 65.598),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_222_000),
                origin: "BINANCE-PERP", timeframe: "4h", open: 112778.119, high: 113295.641,
                low: 112663.104, close: 113151.724, volume: 54.580),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_236_400),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113151.724, high: 113590.562,
                low: 113082.700, close: 113451.387, volume: 33.340),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_250_800),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113451.387, high: 113735.791,
                low: 113280.759, close: 113624.933, volume: 14.079),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_265_200),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113624.933, high: 113948.534,
                low: 113449.675, close: 113766.369, volume: 41.223),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_279_600),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113766.369, high: 114259.264,
                low: 113593.397, close: 114116.354, volume: 57.309),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_294_000),
                origin: "BINANCE-PERP", timeframe: "4h", open: 114116.354, high: 114213.040,
                low: 113715.480, close: 113871.329, volume: 12.659),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_308_400),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113871.329, high: 113957.767,
                low: 113532.921, close: 113714.048, volume: 90.224),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_322_800),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113714.048, high: 113872.512,
                low: 113319.508, close: 113506.077, volume: 87.709),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_337_200),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113506.077, high: 113664.396,
                low: 112924.401, close: 113099.608, volume: 36.600),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_351_600),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113099.608, high: 113409.213,
                low: 113017.631, close: 113294.656, volume: 37.610),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_366_000),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113294.656, high: 113615.211,
                low: 113131.944, close: 113514.416, volume: 65.764),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_380_400),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113514.416, high: 113815.952,
                low: 113347.624, close: 113690.476, volume: 71.952),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_394_800),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113690.476, high: 114006.647,
                low: 113556.794, close: 113887.518, volume: 77.209),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_409_200),
                origin: "BINANCE-PERP", timeframe: "4h", open: 113887.518, high: 114144.708,
                low: 113717.629, close: 114072.832, volume: 50.186),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_423_600),
                origin: "BINANCE-PERP", timeframe: "4h", open: 114072.832, high: 114749.681,
                low: 113982.601, close: 114571.661, volume: 59.477),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_438_000),
                origin: "BINANCE-PERP", timeframe: "4h", open: 114571.661, high: 115096.730,
                low: 114473.824, close: 115007.918, volume: 90.715),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_452_400),
                origin: "BINANCE-PERP", timeframe: "4h", open: 115007.918, high: 115431.071,
                low: 114942.823, close: 115298.790, volume: 60.157),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_466_800),
                origin: "BINANCE-PERP", timeframe: "4h", open: 115298.790, high: 115460.527,
                low: 114830.574, close: 114932.311, volume: 18.551),
            DatabaseCandle(
                symbol: "BTCUSDC", timestamp: Date(timeIntervalSince1970: 1_767_481_200),
                origin: "BINANCE-PERP", timeframe: "4h", open: 114932.311, high: 115549.925,
                low: 114821.756, close: 115385.102, volume: 85.553),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_222_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 86442.253, high: 86530.872,
                low: 86079.405, close: 86132.273, volume: 60.651),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_225_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 86132.273, high: 86581.158,
                low: 86040.404, close: 86480.660, volume: 16.976),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_229_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 86480.660, high: 86907.419,
                low: 86425.963, close: 86829.148, volume: 25.152),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_232_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 86829.148, high: 86945.307,
                low: 86501.063, close: 86584.126, volume: 19.813),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_236_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 86584.126, high: 86861.681,
                low: 86484.269, close: 86795.785, volume: 87.824),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_240_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 86795.785, high: 86892.753,
                low: 86400.920, close: 86531.688, volume: 62.616),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_243_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 86531.688, high: 86665.529,
                low: 86311.714, close: 86382.098, volume: 73.231),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_247_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 86382.098, high: 86437.313,
                low: 86099.028, close: 86239.102, volume: 55.313),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_250_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 86239.102, high: 86327.307,
                low: 85918.023, close: 85993.430, volume: 43.185),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_254_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 85993.430, high: 86375.396,
                low: 85876.808, close: 86310.356, volume: 77.417),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_258_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 86310.356, high: 86391.067,
                low: 85870.046, close: 86010.559, volume: 43.956),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_261_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 86010.559, high: 86296.989,
                low: 85868.624, close: 86206.152, volume: 94.621),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_265_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 86206.152, high: 86319.490,
                low: 85891.667, close: 85940.543, volume: 33.711),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_268_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 85940.543, high: 86186.617,
                low: 85865.643, close: 86087.167, volume: 45.740),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_272_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 86087.167, high: 86434.873,
                low: 85954.736, close: 86315.094, volume: 73.040),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_276_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 86315.094, high: 86807.320,
                low: 86190.494, close: 86671.901, volume: 58.858),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_279_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 86671.901, high: 86947.965,
                low: 86562.376, close: 86820.141, volume: 49.177),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_283_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 86820.141, high: 86930.503,
                low: 86532.134, close: 86645.199, volume: 14.101),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_286_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 86645.199, high: 86736.167,
                low: 86193.425, close: 86303.122, volume: 51.155),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_290_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 86303.122, high: 86355.456,
                low: 86087.931, close: 86159.822, volume: 71.084),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_294_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 86159.822, high: 86542.561,
                low: 86031.961, close: 86432.556, volume: 53.837),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_297_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 86432.556, high: 86557.020,
                low: 86159.927, close: 86222.081, volume: 45.750),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_301_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 86222.081, high: 86282.540,
                low: 85991.900, close: 86113.085, volume: 28.943),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_304_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 86113.085, high: 86548.997,
                low: 85974.602, close: 86495.457, volume: 15.424),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_308_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 86495.457, high: 86825.083,
                low: 86410.331, close: 86700.812, volume: 53.642),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_312_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 86700.812, high: 87155.933,
                low: 86562.679, close: 87066.061, volume: 89.746),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_315_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 87066.061, high: 87442.299,
                low: 86979.840, close: 87331.049, volume: 15.335),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_319_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 87331.049, high: 87593.236,
                low: 87277.597, close: 87465.353, volume: 91.248),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_322_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 87465.353, high: 87773.984,
                low: 87336.638, close: 87688.382, volume: 66.518),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_326_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 87688.382, high: 87793.458,
                low: 87412.955, close: 87469.350, volume: 45.632),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_330_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 87469.350, high: 87562.122,
                low: 87187.958, close: 87287.852, volume: 34.741),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_333_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 87287.852, high: 87480.226,
                low: 87169.156, close: 87398.801, volume: 41.378),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_337_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 87398.801, high: 87581.048,
                low: 87314.610, close: 87512.286, volume: 29.708),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_340_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 87512.286, high: 87955.068,
                low: 87446.100, close: 87855.928, volume: 14.071),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_344_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 87855.928, high: 87969.577,
                low: 87475.328, close: 87616.305, volume: 41.130),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_348_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 87616.305, high: 87753.778,
                low: 87192.715, close: 87245.043, volume: 59.109),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_351_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 87245.043, high: 87674.889,
                low: 87106.296, close: 87568.827, volume: 56.724),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_355_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 87568.827, high: 87683.180,
                low: 87215.564, close: 87321.227, volume: 58.057),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_358_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 87321.227, high: 87665.103,
                low: 87264.770, close: 87592.025, volume: 48.466),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_362_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 87592.025, high: 87815.275,
                low: 87451.884, close: 87742.312, volume: 39.729),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_366_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 87742.312, high: 87843.588,
                low: 87502.286, close: 87611.362, volume: 89.383),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_369_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 87611.362, high: 87895.315,
                low: 87526.491, close: 87825.605, volume: 94.734),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_373_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 87825.605, high: 88278.018,
                low: 87683.058, close: 88146.942, volume: 68.813),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_376_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 88146.942, high: 88341.657,
                low: 88019.622, close: 88290.755, volume: 96.324),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_380_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 88290.755, high: 88676.624,
                low: 88156.719, close: 88595.046, volume: 31.261),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_384_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 88595.046, high: 88837.211,
                low: 88455.120, close: 88776.590, volume: 44.834),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_387_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 88776.590, high: 88989.122,
                low: 88697.133, close: 88880.628, volume: 25.890),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_391_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 88880.628, high: 89327.171,
                low: 88737.791, close: 89213.143, volume: 29.105),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_394_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 89213.143, high: 89475.249,
                low: 89136.979, close: 89346.438, volume: 75.317),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_398_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 89346.438, high: 89649.790,
                low: 89295.287, close: 89572.682, volume: 45.861),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_402_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 89572.682, high: 89636.948,
                low: 89174.695, close: 89313.187, volume: 94.259),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_405_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 89313.187, high: 89697.625,
                low: 89258.550, close: 89585.343, volume: 56.342),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_409_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 89585.343, high: 89862.442,
                low: 89512.997, close: 89775.931, volume: 44.194),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_412_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 89775.931, high: 89892.308,
                low: 89463.256, close: 89593.144, volume: 50.535),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_416_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 89593.144, high: 89836.075,
                low: 89452.647, close: 89708.364, volume: 50.606),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_420_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 89708.364, high: 89785.549,
                low: 89231.434, close: 89339.630, volume: 79.228),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_423_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 89339.630, high: 89604.123,
                low: 89282.051, close: 89494.420, volume: 26.448),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_427_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 89494.420, high: 89589.003,
                low: 89076.781, close: 89174.776, volume: 64.630),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_430_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 89174.776, high: 89463.182,
                low: 89031.173, close: 89409.158, volume: 58.930),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_434_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 89409.158, high: 89483.269,
                low: 89223.464, close: 89289.283, volume: 82.885),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_438_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 89289.283, high: 89361.517,
                low: 89118.503, close: 89167.789, volume: 97.786),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_441_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 89167.789, high: 89622.327,
                low: 89097.839, close: 89529.522, volume: 81.836),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_445_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 89529.522, high: 89632.620,
                low: 89139.471, close: 89195.082, volume: 43.219),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_448_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 89195.082, high: 89648.320,
                low: 89089.651, close: 89543.238, volume: 83.909),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_452_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 89543.238, high: 89899.602,
                low: 89460.597, close: 89755.880, volume: 79.148),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_456_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 89755.880, high: 89831.600,
                low: 89452.707, close: 89563.623, volume: 44.867),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_459_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 89563.623, high: 89796.547,
                low: 89504.758, close: 89691.534, volume: 55.414),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_463_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 89691.534, high: 90048.356,
                low: 89548.330, close: 89924.591, volume: 14.581),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_466_800),
                origin: "MEXC-PERP", timeframe: "1h", open: 89924.591, high: 90017.713,
                low: 89653.849, close: 89747.961, volume: 78.128),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_470_400),
                origin: "MEXC-PERP", timeframe: "1h", open: 89747.961, high: 90161.014,
                low: 89631.075, close: 90054.440, volume: 37.546),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_474_000),
                origin: "MEXC-PERP", timeframe: "1h", open: 90054.440, high: 90537.880,
                low: 89938.247, close: 90410.466, volume: 82.950),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_477_600),
                origin: "MEXC-PERP", timeframe: "1h", open: 90410.466, high: 90472.682,
                low: 90089.563, close: 90162.846, volume: 42.771),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_481_200),
                origin: "MEXC-PERP", timeframe: "1h", open: 90162.846, high: 90241.010,
                low: 89751.555, close: 89879.376, volume: 39.433),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_222_000),
                origin: "MEXC-PERP", timeframe: "4h", open: 47018.347, high: 47168.917,
                low: 46960.002, close: 47129.032, volume: 42.565),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_236_400),
                origin: "MEXC-PERP", timeframe: "4h", open: 47129.032, high: 47278.100,
                low: 47083.443, close: 47218.096, volume: 71.365),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_250_800),
                origin: "MEXC-PERP", timeframe: "4h", open: 47218.096, high: 47350.199,
                low: 47185.469, close: 47312.556, volume: 30.087),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_265_200),
                origin: "MEXC-PERP", timeframe: "4h", open: 47312.556, high: 47375.733,
                low: 47111.580, close: 47153.108, volume: 72.346),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_279_600),
                origin: "MEXC-PERP", timeframe: "4h", open: 47153.108, high: 47346.554,
                low: 47076.997, close: 47288.579, volume: 86.058),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_294_000),
                origin: "MEXC-PERP", timeframe: "4h", open: 47288.579, high: 47536.159,
                low: 47240.532, close: 47479.442, volume: 73.947),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_308_400),
                origin: "MEXC-PERP", timeframe: "4h", open: 47479.442, high: 47518.375,
                low: 47314.316, close: 47365.204, volume: 87.328),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_322_800),
                origin: "MEXC-PERP", timeframe: "4h", open: 47365.204, high: 47581.753,
                low: 47321.568, close: 47554.050, volume: 52.863),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_337_200),
                origin: "MEXC-PERP", timeframe: "4h", open: 47554.050, high: 47619.023,
                low: 47420.822, close: 47453.063, volume: 26.738),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_351_600),
                origin: "MEXC-PERP", timeframe: "4h", open: 47453.063, high: 47584.082,
                low: 47392.987, close: 47534.019, volume: 99.769),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_366_000),
                origin: "MEXC-PERP", timeframe: "4h", open: 47534.019, high: 47633.821,
                low: 47469.678, close: 47597.403, volume: 31.153),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_380_400),
                origin: "MEXC-PERP", timeframe: "4h", open: 47597.403, high: 47838.198,
                low: 47552.151, close: 47798.958, volume: 92.340),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_394_800),
                origin: "MEXC-PERP", timeframe: "4h", open: 47798.958, high: 47923.884,
                low: 47761.232, close: 47880.306, volume: 74.052),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_409_200),
                origin: "MEXC-PERP", timeframe: "4h", open: 47880.306, high: 48046.046,
                low: 47851.108, close: 48015.935, volume: 50.719),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_423_600),
                origin: "MEXC-PERP", timeframe: "4h", open: 48015.935, high: 48154.226,
                low: 47959.676, close: 48097.352, volume: 36.518),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_438_000),
                origin: "MEXC-PERP", timeframe: "4h", open: 48097.352, high: 48145.906,
                low: 47874.393, close: 47924.960, volume: 92.595),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_452_400),
                origin: "MEXC-PERP", timeframe: "4h", open: 47924.960, high: 47973.114,
                low: 47732.780, close: 47791.409, volume: 29.129),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_466_800),
                origin: "MEXC-PERP", timeframe: "4h", open: 47791.409, high: 48038.376,
                low: 47734.370, close: 47988.925, volume: 16.115),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_481_200),
                origin: "MEXC-PERP", timeframe: "4h", open: 47988.925, high: 48047.870,
                low: 47814.898, close: 47862.984, volume: 58.676),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_222_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 70945.691, high: 71193.733,
                low: 70831.848, close: 71125.685, volume: 92.933),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_225_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71125.685, high: 71352.430,
                low: 71037.861, close: 71263.193, volume: 97.939),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_229_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71263.193, high: 71348.021,
                low: 71023.590, close: 71134.197, volume: 25.172),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_232_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71134.197, high: 71527.062,
                low: 71034.069, close: 71424.519, volume: 69.118),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_236_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71424.519, high: 71472.946,
                low: 71119.071, close: 71199.973, volume: 78.837),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_240_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71199.973, high: 71282.049,
                low: 71028.846, close: 71090.574, volume: 17.532),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_243_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71090.574, high: 71175.173,
                low: 70731.850, close: 70820.050, volume: 81.499),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_247_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 70820.050, high: 71053.923,
                low: 70728.316, close: 70996.213, volume: 10.446),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_250_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 70996.213, high: 71270.792,
                low: 70940.517, close: 71184.299, volume: 51.873),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_254_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71184.299, high: 71231.602,
                low: 70971.944, close: 71022.084, volume: 54.003),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_258_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71022.084, high: 71097.755,
                low: 70865.575, close: 70941.725, volume: 81.817),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_261_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 70941.725, high: 71299.437,
                low: 70901.537, close: 71211.967, volume: 13.390),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_265_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71211.967, high: 71509.180,
                low: 71110.012, close: 71415.150, volume: 25.707),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_268_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71415.150, high: 71715.313,
                low: 71347.117, close: 71641.636, volume: 26.360),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_272_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71641.636, high: 71972.786,
                low: 71579.776, close: 71888.012, volume: 33.820),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_276_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71888.012, high: 72102.558,
                low: 71845.057, close: 72051.515, volume: 24.629),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_279_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72051.515, high: 72341.993,
                low: 71959.647, close: 72274.271, volume: 32.153),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_283_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72274.271, high: 72328.258,
                low: 72010.034, close: 72063.440, volume: 58.962),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_286_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72063.440, high: 72318.479,
                low: 71956.328, close: 72205.740, volume: 92.021),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_290_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72205.740, high: 72458.581,
                low: 72138.498, close: 72387.426, volume: 56.708),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_294_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72387.426, high: 72591.737,
                low: 72295.644, close: 72514.697, volume: 47.279),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_297_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72514.697, high: 72740.832,
                low: 72474.537, close: 72681.302, volume: 79.541),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_301_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72681.302, high: 72918.737,
                low: 72591.032, close: 72831.157, volume: 54.390),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_304_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72831.157, high: 72894.783,
                low: 72562.464, close: 72642.544, volume: 18.553),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_308_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72642.544, high: 72987.689,
                low: 72578.525, close: 72888.875, volume: 97.156),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_312_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72888.875, high: 72977.656,
                low: 72522.998, close: 72608.490, volume: 23.036),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_315_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72608.490, high: 72661.877,
                low: 72389.058, close: 72487.316, volume: 42.022),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_319_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72487.316, high: 72786.419,
                low: 72376.555, close: 72687.313, volume: 59.971),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_322_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72687.313, high: 72856.623,
                low: 72591.334, close: 72794.431, volume: 84.736),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_326_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72794.431, high: 72895.085,
                low: 72396.257, close: 72487.190, volume: 25.521),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_330_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72487.190, high: 72750.762,
                low: 72378.521, close: 72691.810, volume: 10.631),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_333_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72691.810, high: 72736.677,
                low: 72378.766, close: 72463.264, volume: 27.136),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_337_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72463.264, high: 72599.763,
                low: 72366.140, close: 72546.360, volume: 73.805),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_340_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72546.360, high: 72590.850,
                low: 72239.721, close: 72348.195, volume: 90.890),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_344_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72348.195, high: 72431.057,
                low: 72070.176, close: 72152.089, volume: 40.824),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_348_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72152.089, high: 72246.827,
                low: 71980.595, close: 72068.990, volume: 64.064),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_351_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72068.990, high: 72169.576,
                low: 71830.731, close: 71884.960, volume: 74.916),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_355_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71884.960, high: 72236.148,
                low: 71790.484, close: 72186.437, volume: 41.251),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_358_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72186.437, high: 72475.953,
                low: 72117.600, close: 72380.285, volume: 58.015),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_362_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72380.285, high: 72455.493,
                low: 72160.563, close: 72273.063, volume: 90.943),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_366_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72273.063, high: 72620.317,
                low: 72216.320, close: 72506.367, volume: 72.535),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_369_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72506.367, high: 72572.934,
                low: 72226.673, close: 72270.295, volume: 62.814),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_373_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72270.295, high: 72379.208,
                low: 72018.614, close: 72112.320, volume: 31.433),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_376_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72112.320, high: 72216.216,
                low: 71822.623, close: 71882.226, volume: 44.231),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_380_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 71882.226, high: 72183.610,
                low: 71818.751, close: 72140.598, volume: 21.808),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_384_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72140.598, high: 72451.604,
                low: 72073.745, close: 72343.287, volume: 71.362),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_387_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72343.287, high: 72519.014,
                low: 72285.070, close: 72475.208, volume: 77.170),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_391_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72475.208, high: 72700.612,
                low: 72399.905, close: 72599.095, volume: 32.409),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_394_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72599.095, high: 72768.653,
                low: 72520.754, close: 72686.023, volume: 87.657),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_398_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72686.023, high: 72913.518,
                low: 72592.787, close: 72806.377, volume: 15.145),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_402_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72806.377, high: 73073.856,
                low: 72762.675, close: 72981.026, volume: 94.996),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_405_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72981.026, high: 73206.485,
                low: 72928.144, close: 73112.240, volume: 12.068),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_409_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73112.240, high: 73507.205,
                low: 73006.593, close: 73411.143, volume: 88.027),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_412_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73411.143, high: 73523.247,
                low: 73259.403, close: 73320.466, volume: 13.013),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_416_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73320.466, high: 73437.151,
                low: 72920.275, close: 73030.194, volume: 93.048),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_420_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73030.194, high: 73253.824,
                low: 72967.149, close: 73199.004, volume: 99.518),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_423_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73199.004, high: 73241.351,
                low: 72934.956, close: 72974.621, volume: 41.368),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_427_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72974.621, high: 73193.320,
                low: 72888.157, close: 73108.649, volume: 31.379),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_430_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73108.649, high: 73346.160,
                low: 73057.977, close: 73259.475, volume: 21.544),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_434_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73259.475, high: 73515.701,
                low: 73152.290, close: 73470.425, volume: 96.755),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_438_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73470.425, high: 73569.490,
                low: 73066.791, close: 73176.763, volume: 40.912),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_441_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73176.763, high: 73247.035,
                low: 72857.896, close: 72927.253, volume: 56.498),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_445_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72927.253, high: 73209.838,
                low: 72851.055, close: 73098.782, volume: 16.694),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_448_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73098.782, high: 73148.929,
                low: 72707.232, close: 72803.151, volume: 77.732),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_452_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72803.151, high: 72987.272,
                low: 72732.909, close: 72946.945, volume: 54.877),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_456_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72946.945, high: 73251.602,
                low: 72863.099, close: 73199.450, volume: 46.546),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_459_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73199.450, high: 73274.227,
                low: 72954.768, close: 72995.650, volume: 74.758),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_463_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72995.650, high: 73051.535,
                low: 72778.307, close: 72823.399, volume: 90.846),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_466_800),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72823.399, high: 73094.060,
                low: 72774.729, close: 73053.637, volume: 49.332),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_470_400),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73053.637, high: 73301.770,
                low: 72959.395, close: 73235.652, volume: 23.773),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_474_000),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73235.652, high: 73352.406,
                low: 72990.610, close: 73101.285, volume: 97.542),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_477_600),
                origin: "BINANCE-PERP", timeframe: "1h", open: 73101.285, high: 73191.956,
                low: 72930.254, close: 72999.664, volume: 55.587),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_481_200),
                origin: "BINANCE-PERP", timeframe: "1h", open: 72999.664, high: 73092.553,
                low: 72649.213, close: 72767.107, volume: 24.655),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_222_000),
                origin: "BINANCE-PERP", timeframe: "4h", open: 100801.745, high: 101279.726,
                low: 100731.499, close: 101139.532, volume: 92.772),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_236_400),
                origin: "BINANCE-PERP", timeframe: "4h", open: 101139.532, high: 101692.742,
                low: 101074.278, close: 101532.693, volume: 93.633),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_250_800),
                origin: "BINANCE-PERP", timeframe: "4h", open: 101532.693, high: 101814.391,
                low: 101476.540, close: 101703.310, volume: 59.937),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_265_200),
                origin: "BINANCE-PERP", timeframe: "4h", open: 101703.310, high: 101938.945,
                low: 101610.148, close: 101828.111, volume: 10.020),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_279_600),
                origin: "BINANCE-PERP", timeframe: "4h", open: 101828.111, high: 102327.601,
                low: 101728.626, close: 102241.540, volume: 66.835),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_294_000),
                origin: "BINANCE-PERP", timeframe: "4h", open: 102241.540, high: 102809.608,
                low: 102130.077, close: 102680.786, volume: 83.085),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_308_400),
                origin: "BINANCE-PERP", timeframe: "4h", open: 102680.786, high: 103202.061,
                low: 102551.857, close: 103080.320, volume: 79.775),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_322_800),
                origin: "BINANCE-PERP", timeframe: "4h", open: 103080.320, high: 103584.041,
                low: 102945.709, close: 103460.662, volume: 57.008),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_337_200),
                origin: "BINANCE-PERP", timeframe: "4h", open: 103460.662, high: 103991.692,
                low: 103398.730, close: 103884.324, volume: 76.608),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_351_600),
                origin: "BINANCE-PERP", timeframe: "4h", open: 103884.324, high: 104472.858,
                low: 103779.268, close: 104330.357, volume: 25.607),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_366_000),
                origin: "BINANCE-PERP", timeframe: "4h", open: 104330.357, high: 104548.895,
                low: 104179.101, close: 104479.251, volume: 49.852),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_380_400),
                origin: "BINANCE-PERP", timeframe: "4h", open: 104479.251, high: 104923.652,
                low: 104313.691, close: 104803.028, volume: 84.535),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_394_800),
                origin: "BINANCE-PERP", timeframe: "4h", open: 104803.028, high: 104912.603,
                low: 104381.228, close: 104510.982, volume: 62.508),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_409_200),
                origin: "BINANCE-PERP", timeframe: "4h", open: 104510.982, high: 104659.804,
                low: 104140.501, close: 104197.920, volume: 41.198),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_423_600),
                origin: "BINANCE-PERP", timeframe: "4h", open: 104197.920, high: 104624.205,
                low: 104098.970, close: 104553.774, volume: 13.403),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_438_000),
                origin: "BINANCE-PERP", timeframe: "4h", open: 104553.774, high: 104956.785,
                low: 104475.918, close: 104877.844, volume: 63.146),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_452_400),
                origin: "BINANCE-PERP", timeframe: "4h", open: 104877.844, high: 105031.232,
                low: 104515.402, close: 104631.671, volume: 72.420),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_466_800),
                origin: "BINANCE-PERP", timeframe: "4h", open: 104631.671, high: 104707.905,
                low: 104172.301, close: 104286.173, volume: 92.192),
            DatabaseCandle(
                symbol: "ETHUSDC", timestamp: Date(timeIntervalSince1970: 1_767_481_200),
                origin: "BINANCE-PERP", timeframe: "4h", open: 104286.173, high: 104351.184,
                low: 103954.717, close: 104091.841, volume: 18.763),
        ]
    }
}
