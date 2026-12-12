import ActivityKit
import Foundation

struct RaceDayActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let checkpoint: String
        let fuel: String
        let cutoff: String
        let nextChange: Date?
        let paused: Bool
    }
    let raceName: String
    let sessionID: UUID
}
