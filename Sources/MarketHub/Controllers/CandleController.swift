import Fluent
import Vapor

struct CandlesController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let todos = routes.grouped("candles")

        todos.get(use: self.getCandles)
    }

    @Sendable
    func getCandles(req: Request) async throws -> [Candle] {
        guard let symbol = req.query[String.self, at: "symbol"], !symbol.isEmpty else {
            throw Abort(.badRequest, reason: "symbol query parameter is required")
        }

        guard let timeframe = req.query[String.self, at: "timeframe"], !timeframe.isEmpty else {
            throw Abort(.badRequest, reason: "timeframe query parameter is required")
        }

        let start = req.query[Date.self, at: "start"]
        var end = req.query[Date.self, at: "end"]
        if start == nil && end == nil {
            end = Date()
        }

        let limit = req.query[Int.self, at: "limit"]
        if let _ = limit, let _ = start, let _ = end {
            throw Abort(.badRequest, reason: "limit, start, and end query parameters cannot be used all together")
        }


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

        query.filter(\.$origin == origin)

        if let limit = limit {
            if let _ = start {
                query.sort(\.$timestamp, .ascending)
            } else if let _ = end {
                query.sort(\.$timestamp, .descending)
            }
            query.limit(limit)  //TODO: Limit should compute the relative start/end timestamp if only one is provided
        }
        let candles = try await query.all()
        return candles.map{ $0.toModel() }.sorted(by: { $0.timestamp < $1.timestamp })
    }
}
