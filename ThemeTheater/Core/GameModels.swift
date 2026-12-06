import Foundation

enum ThemeFamily: String, Codable, CaseIterable, Identifiable {
    case discipline, observation, hierarchy, creed, appraisal, field
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .discipline: return "纪律规训"
        case .observation: return "监视观察"
        case .hierarchy: return "阶层奴役"
        case .creed: return "戒律结社"
        case .appraisal: return "考评胁迫"
        case .field: return "执行任务"
        }
    }
    var icon: String {
        switch self {
        case .discipline: return "figure.stand"
        case .observation: return "eyeball"
        case .hierarchy: return "crown"
        case .creed: return "moon.stars"
        case .appraisal: return "chart.bar"
        case .field: return "scope"
        }
    }
}

enum SceneLocation: String, Codable, CaseIterable {
    case bedroom, corridor, optional
    var displayName: String {
        switch self {
        case .bedroom: return "卧室"
        case .corridor: return "楼道"
        case .optional: return "任选"
        }
    }
}

enum TaskKind: String, Codable, CaseIterable {
    case pose, command, service, mood, wear, place, duty
    var needsTimer: Bool {
        switch self {
        case .pose, .mood, .place, .duty: return true
        default: return false
        }
    }
}

struct GameTask: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var instruction: String
    var kind: TaskKind
    var location: SceneLocation
    var holdSeconds: Int
    var minDepth: Int
    var minRank: Int
    var photoCount: Int
    var repeatable: Bool
    var needsTimer: Bool {
        switch kind {
        case .pose, .mood, .place, .duty: return true
        default: return false
        }
    }
    var estimatedMinutes: Int { Swift.max(1, Int(ceil(Double(holdSeconds) / 60.0))) }
}

struct WardrobeSlot: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var stake: Int
    var layer: Int
    var isWorn: Bool
    static let defaults: [WardrobeSlot] = [
        WardrobeSlot(id: "outer", name: "外衣", stake: 2, layer: 0, isWorn: true),
        WardrobeSlot(id: "shoes", name: "鞋子", stake: 1, layer: 1, isWorn: true),
        WardrobeSlot(id: "socks", name: "袜子", stake: 2, layer: 2, isWorn: true),
        WardrobeSlot(id: "bottom", name: "下装", stake: 3, layer: 3, isWorn: true),
        WardrobeSlot(id: "top", name: "上装", stake: 3, layer: 4, isWorn: true),
        WardrobeSlot(id: "inner", name: "内衣", stake: 5, layer: 5, isWorn: true),
        WardrobeSlot(id: "base", name: "底衣", stake: 6, layer: 6, isWorn: true),
    ]
}

struct ThemeDefinition: Codable, Identifiable, Hashable {
    var id: String
    var family: ThemeFamily
    var name: String
    var subtitle: String
    var icon: String
    var isFlagship: Bool
    var maxDepth: Int
    var signature: String
    var upRanks: [String]
    var downRanks: [String]
    var secretLines: [String]
    var tasks: [GameTask]
    var eventPool: [String]
    var endings: [String]
    var intro: String
    var accentHex: String
    var rankCount: Int { upRanks.count + downRanks.count }
    static func == (lhs: ThemeDefinition, rhs: ThemeDefinition) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

enum PlayStatus: String, Codable {
    case active, paused, completed, abandoned
}

struct PlaySession: Codable, Identifiable {
    var id: String
    var albumID: String
    var themeID: String
    var familyID: String
    var startedAt: Date
    var updatedAt: Date
    var status: PlayStatus
    var seed: UInt64
    var roundIndex: Int
    var taskIDs: [String]
    var completedTaskIDs: [String]
    var wardrobe: [WardrobeSlot]
    var removedSlotIDs: [String]
    var rankIndex: Int
    var depth: Int
    var obedience: Int
    var shame: Int
    var signatureValue: Int
    var eventLog: [String]
    var caption: String
    static func displayName(for date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd-HHmmss"
        return "游玩-\(f.string(from: date))"
    }
}

struct PlayAlbum: Codable, Identifiable {
    var id: String
    var familyID: String
    var themeID: String
    var themeName: String
    var sessionID: String
    var caption: String
    var startedAt: Date
    var assetIDs: [String]
    var reportIDs: [String]
}
