import Fluent
import Foundation

actor ChartContext {
    init(db: any Database) {
        self.db = db
    }

    private let db: any Database


}
