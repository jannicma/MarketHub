import Fluent
import Foundation

actor ChartContext {
    init(db: any Database) {
        self.db = db
        self.updater = ChartUpdater(db: db)
    }

    private let db: any Database
    private let updater: ChartUpdater


    public func start() async {
        await updater.startUpdateTask()
    }

    public func stop() async {
        await updater.stopUpdateTask()
    }
}
