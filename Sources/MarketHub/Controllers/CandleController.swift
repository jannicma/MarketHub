import Fluent
import Vapor

struct CandlesController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let todos = routes.grouped("candles")

        todos.get(use: self.getCandles)
    }

    @Sendable
    func getCandles(req: Request) async throws -> [Candle] {
        guard let symbol = req.query[String.self, at: "symbol"] else {
            throw Abort(.badRequest, reason: "symbol query parameter is required")
        }

        guard let timeframe = req.query[String.self, at: "timeframe"] else {
            throw Abort(.badRequest, reason: "timeframe query parameter is required")
        }

        let start = req.query[Date.self, at: "start"]
        var end = req.query[Date.self, at: "end"]
        if start == nil && end == nil {
            end = Date()
        }

        let limit = req.query[Int.self, at: "limit"]
        let origin = req.query[String.self, at: "origin"] ?? "MEXC-PERP" //TODO: Get default from somewhere

        let query = DatabaseCandle.query(on: req.db)
        query.filter(\.$symbol == symbol)
        query.filter(\.$timeframe == timeframe)

        if let start = start {
            query.filter(\.$timestamp >= start)
        }
        if let end = end {
            query.filter(\.$timestamp <= end)
        }
        if let origin = origin {
            query.filter(\.$origin == origin)
        }
        if let limit = limit {
            query.limit(limit)  //TODO: Limit should compute the relative start/end timestamp if only one is provided
        }
        let candles = try await query.all()
        return candles.map{ $0.toModel() }
    }
}
