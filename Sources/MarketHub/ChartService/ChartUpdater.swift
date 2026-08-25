import Fluent
import Foundation

actor ChartUpdater {
    init(db: any Database) {
        self.db = db
    }

    private let db: any Database
    private var updateTask: Task<Void, any Error>?

    func startUpdateTask(){
        if updateTask != nil { return }

        updateTask = Task{
            do {
                while Task.isCancelled == false {
                    try await Task.sleep(for: .seconds(60 * 5))
                    try await refreshCharts()
                }
            } catch {
                print(error)
            }
        }
    }

    func stopUpdateTask() {
        updateTask?.cancel()
        updateTask = nil
    }

    private func refreshCharts() async throws {

    }
}
