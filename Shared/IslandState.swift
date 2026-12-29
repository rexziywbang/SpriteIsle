import Foundation

struct IslandState: Hashable, Codable {
    let number: Int
    let poses: [Data]
    var beat = 0

    var label: String { "NO. \(String(format: "%03d", number))" }
    var pose: Int { beat % max(poses.count, 1) }
}
