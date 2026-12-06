import Foundation
import Combine

/// 主题游玩引擎：负责会话生命周期、随机抽取（保证重玩新鲜）、
/// 衣着自定义、等级推进与三级相册索引。所有状态经 StorageManager 加密落盘。
final class GameEngine: ObservableObject {

    static let shared = GameEngine()
    private let storage = StorageManager.shared
    private let crypto = CryptoManager.shared

    @Published var sessions: [String: PlaySession] = [:]
    @Published var albums: [PlayAlbum] = []
    @Published var wardrobe: [WardrobeSlot] = WardrobeSlot.defaults
    @Published var activeSessionID: String?
    @Published var lastEvent: String = ""

    private let sessionsName = "game.sessions"
    private let albumsName = "game.albums"
    private let wardrobeName = "game.wardrobe"
    private let historyName = "game.history"

    /// 每个主题最近抽过的任务，用于冷却去重，保证同一主题重玩也是新组合。
    private var recentTasks: [String: [String]] = [:]

    private init() { reload() }

    // MARK: - 持久化

    func reload() {
        sessions = (try? storage.loadCodable([String: PlaySession].self, name: sessionsName)) ?? [:]
        albums = (try? storage.loadCodable([PlayAlbum].self, name: albumsName)) ?? []
        wardrobe = (try? storage.loadCodable([WardrobeSlot].self, name: wardrobeName)) ?? WardrobeSlot.defaults
        recentTasks = (try? storage.loadCodable([String: [String]].self, name: historyName)) ?? [:]
    }

    private func persist() {
        try? storage.saveCodable(sessions, as: sessionsName)
        try? storage.saveCodable(albums, as: albumsName)
        try? storage.saveCodable(wardrobe, as: wardrobeName)
        try? storage.saveCodable(recentTasks, as: historyName)
    }

    // MARK: - 衣着自定义

    func updateWardrobe(_ slots: [WardrobeSlot]) {
        wardrobe = slots
        persist()
    }

    func setSlotWorn(id: String, worn: Bool) {
        guard let i = wardrobe.firstIndex(where: { $0.id == id }) else { return }
        wardrobe[i].isWorn = worn
        persist()
    }

    func setSlotStake(id: String, stake: Int) {
        guard let i = wardrobe.firstIndex(where: { $0.id == id }) else { return }
        wardrobe[i].stake = max(0, stake)
        persist()
    }

    /// 当前穿在身上的衣物，按脱衣顺序排列。
    var wornSlots: [WardrobeSlot] {
        wardrobe.filter { $0.isWorn }.sorted { $0.layer < $1.layer }
    }

    // MARK: - 会话创建

    @discardableResult
    func startSession(theme: ThemeDefinition) throws -> PlaySession {
        let now = Date()
        let albumID = "play-\(Int(now.timeIntervalSince1970))-\(UUID().uuidString.prefix(6))"
        _ = try crypto.albumKey(for: albumID)   // 建立该相册独立数据密钥

        // 随机种子：时间 + 随机，保证同一主题每次都是不同的任务组合。
        let seed = UInt64(now.timeIntervalSince1970) ^ UInt64(UUID().uuidString.hashValue & Int.max)
        let tasks = drawTasks(for: theme, seed: seed, count: min(6, theme.tasks.count))

        let session = PlaySession(
            id: UUID().uuidString,
            albumID: albumID,
            themeID: theme.id,
            familyID: theme.family.rawValue,
            startedAt: now,
            updatedAt: now,
            status: .active,
            seed: seed,
            roundIndex: 0,
            taskIDs: tasks.map { $0.id },
            completedTaskIDs: [],
            wardrobe: wardrobe,
            removedSlotIDs: [],
            rankIndex: 0,
            depth: min(1, theme.maxDepth),
            obedience: 50,
            shame: 0,
            signatureValue: 50,
            eventLog: [],
            caption: PlaySession.displayName(for: now)
        )

        let album = PlayAlbum(
            id: albumID, familyID: theme.family.rawValue, themeID: theme.id,
            themeName: theme.name, sessionID: session.id, caption: session.caption,
            startedAt: now, assetIDs: [], reportIDs: []
        )

        sessions[session.id] = session
        albums.insert(album, at: 0)
        activeSessionID = session.id
        persist()
        return session
    }

    /// 确定性伪随机 + 冷却去重：同一个主题重玩也能抽到不同任务序列。
    private func drawTasks(for theme: ThemeDefinition, seed: UInt64, count: Int) -> [GameTask] {
        var pool = theme.tasks
        let cooldown = recentTasks[theme.id] ?? []
        // 优先抽取近期没用过的任务。
        pool.sort { a, b in
            let aRecent = cooldown.contains(a.id) ? 1 : 0
            let bRecent = cooldown.contains(b.id) ? 1 : 0
            if aRecent != bRecent { return aRecent < bRecent }
            return seededRank(a.id, seed: seed) < seededRank(b.id, seed: seed)
        }
        let picked = Array(pool.prefix(count))
        var history = recentTasks[theme.id] ?? []
        history.append(contentsOf: picked.map { $0.id })
        if history.count > 20 { history = Array(history.suffix(20)) }
        recentTasks[theme.id] = history
        return picked
    }

    private func seededRank(_ id: String, seed: UInt64) -> UInt64 {
        var h = seed
        for byte in id.utf8 {
            h = h &* 6364136223846793005 &+ UInt64(byte) &+ 1442695040888963407
            h ^= h >> 33
        }
        return h
    }

    // MARK: - 会话执行

    func session(id: String) -> PlaySession? { sessions[id] }

    func currentSession() -> PlaySession? {
        guard let id = activeSessionID else { return nil }
        return sessions[id]
    }

    func tasks(for session: PlaySession) -> [GameTask] {
        guard let theme = ThemeCatalog.fullTheme(id: session.themeID) else { return [] }
        return session.taskIDs.compactMap { tid in theme.tasks.first { $0.id == tid } }
    }

    func task(id: String, in session: PlaySession) -> GameTask? {
        guard let theme = ThemeCatalog.fullTheme(id: session.themeID) else { return nil }
        return theme.tasks.first { $0.id == id }
    }

    /// 完成一个任务：推进服从度、羞耻值与主题专属数值，随机触发事件。
    @discardableResult
    func completeTask(id: String, in sessionID: String) -> PlaySession? {
        guard var s = sessions[sessionID] else { return nil }
        if !s.completedTaskIDs.contains(id) {
            s.completedTaskIDs.append(id)
            s.obedience = min(100, s.obedience + 6)
            s.shame = min(100, s.shame + 3)
            s.signatureValue = min(100, s.signatureValue + 5)
            s.roundIndex += 1
        }
        // 每个任务有概率触发主题专属随机事件。
        if let theme = ThemeCatalog.fullTheme(id: s.themeID),
           !theme.eventPool.isEmpty, seededRank("\(id)-\(s.roundIndex)", seed: s.seed) % 3 == 0 {
            let event = theme.eventPool[Int(seededRank("e\(s.roundIndex)", seed: s.seed) % UInt64(theme.eventPool.count))]
            s.eventLog.append(event)
            lastEvent = event
            s.signatureValue = max(0, min(100, s.signatureValue + (seededRank(event, seed: s.seed) % 2 == 0 ? 4 : -3)))
        }
        s.updatedAt = Date()
        sessions[sessionID] = s
        persist()
        return s
    }

    /// 剧情事件：完成指定轮数后触发，给出 2–3 个两难选择，改变属性并写入事件日志。
    func pendingEvent(in sessionID: String) -> String? {
        guard let s = sessions[sessionID],
              let theme = ThemeCatalog.fullTheme(id: s.themeID),
              !theme.eventPool.isEmpty else { return nil }
        // 每完成 2 个任务触发一次事件；同一轮不重复
        guard s.roundIndex > 0, s.roundIndex % 2 == 0 else { return nil }
        let idx = Int(seededRank("event-\(s.roundIndex)", seed: s.seed) % UInt64(theme.eventPool.count))
        return theme.eventPool[idx]
    }

    /// 选择剧情分支：0=服从 1=试探 2=抗拒，各自改变服从度/羞耻值/专属值。
    @discardableResult
    func chooseEvent(_ event: String, option: Int, in sessionID: String) -> PlaySession? {
        guard var s = sessions[sessionID] else { return nil }
        let tag = ["服从", "试探", "抗拒"][Swift.max(0, Swift.min(2, option))]
        switch option {
        case 0:
            s.obedience = min(100, s.obedience + 9)
            s.shame = min(100, s.shame + 5)
            s.signatureValue = min(100, s.signatureValue + 6)
        case 1:
            s.obedience = max(0, s.obedience - 2)
            s.shame = min(100, s.shame + 3)
            s.signatureValue = min(100, s.signatureValue + 3)
        default:
            s.obedience = max(0, s.obedience - 8)
            s.shame = max(0, s.shame - 2)
            s.signatureValue = min(100, s.signatureValue + 5)
        }
        s.eventLog.append("\(event) · \(tag)")
        lastEvent = "\(event) · \(tag)"
        s.updatedAt = Date()
        sessions[sessionID] = s
        persist()
        return s
    }

    /// 自动晋升判定：服从度与专属值同时达阈值则升位阶，无需手动点按钮。
    @discardableResult
    func evaluatePromotion(in sessionID: String) -> ( Bool, String) {
        guard var s = sessions[sessionID],
              let theme = ThemeCatalog.fullTheme(id: s.themeID) else { return (false, "") }
        guard s.obedience >= 70 && s.signatureValue >= 70 else { return (false, "") }
        guard s.rankIndex < theme.upRanks.count - 1 else { return (false, "") }
        s.rankIndex += 1
        s.obedience = 50
        s.signatureValue = 50
        s.roundIndex = 0
        let newRank = theme.upRanks[s.rankIndex]
        s.eventLog.append("晋升 → \(newRank)")
        s.updatedAt = Date()
        sessions[sessionID] = s
        persist()
        return (true, newRank)
    }

    /// 全裸判定：所有衣物已褪尽。
    func isFullyNude(_ s: PlaySession) -> Bool {
        let remaining = s.wardrobe.filter { $0.isWorn && !s.removedSlotIDs.contains($0.id) }
        return remaining.isEmpty
    }

    /// 按衣着层序褪下一层，返回被褪下的衣物名。
    @discardableResult
    func removeNextSlot(in sessionID: String) -> String? {
        guard var s = sessions[sessionID] else { return nil }
        let next = s.wardrobe.filter { $0.isWorn && !s.removedSlotIDs.contains($0.id) }
            .sorted { $0.layer < $1.layer }.first
        guard let slot = next else { return nil }
        s.removedSlotIDs.append(slot.id)
        s.shame = min(100, s.shame + slot.stake * 3)
        s.signatureValue = max(0, s.signatureValue - slot.stake * 2)
        s.updatedAt = Date()
        sessions[sessionID] = s
        persist()
        return slot.name
    }

    /// 等级推进：正向上行，负向下行。
    func advanceRank(in sessionID: String, up: Bool) {
        guard var s = sessions[sessionID] else { return }
        s.rankIndex += up ? 1 : -1
        s.updatedAt = Date()
        sessions[sessionID] = s
        persist()
    }

    func setDepth(_ depth: Int, in sessionID: String, maxDepth: Int) {
        guard var s = sessions[sessionID] else { return }
        s.depth = Swift.max(0, Swift.min(maxDepth, depth))
        sessions[sessionID] = s
        persist()
    }

    func finish(sessionID: String) {
        guard var s = sessions[sessionID] else { return }
        s.status = .completed
        s.updatedAt = Date()
        sessions[sessionID] = s
        activeSessionID = nil
        persist()
    }

    func abandon(sessionID: String) {
        guard var s = sessions[sessionID] else { return }
        s.status = .abandoned
        s.updatedAt = Date()
        sessions[sessionID] = s
        activeSessionID = nil
        persist()
    }

    // MARK: - 相册登记（影像由 VideoPipeline 加密写入相册）

    func registerAsset(_ assetID: String, in albumID: String) {
        guard let i = albums.firstIndex(where: { $0.id == albumID }) else { return }
        if !albums[i].assetIDs.contains(assetID) {
            albums[i].assetIDs.append(assetID)
            persist()
        }
    }

    func albums(forFamily familyID: String) -> [PlayAlbum] {
        albums.filter { $0.familyID == familyID }.sorted { $0.startedAt > $1.startedAt }
    }

    func albums(familyID: String, themeID: String) -> [PlayAlbum] {
        albums.filter { $0.familyID == familyID && $0.themeID == themeID }
            .sorted { $0.startedAt > $1.startedAt }
    }

    /// 三级相册：族 → 主题 → 时间戳。
    func hierarchy() -> [(family: ThemeFamily, themes: [(theme: ThemeDefinition, albums: [PlayAlbum])])] {
        var result: [(family: ThemeFamily, themes: [(theme: ThemeDefinition, albums: [PlayAlbum])])] = []
        for family in ThemeFamily.allCases {
            var themeRows: [(theme: ThemeDefinition, albums: [PlayAlbum])] = []
            for theme in ThemeCatalog.complete where theme.family == family {
                let items = self.albums(familyID: family.rawValue, themeID: theme.id)
                if !items.isEmpty {
                    themeRows.append((theme: theme, albums: items))
                }
            }
            if !themeRows.isEmpty {
                result.append((family: family, themes: themeRows))
            }
        }
        return result
    }

    /// 删除相册：销毁数据密钥 + 覆写文件 + 级联移除索引（加密擦除）。
    func deleteAlbum(id: String) {
        guard let album = albums.first(where: { $0.id == id }) else { return }
        if let session = sessions.values.first(where: { $0.albumID == id }) {
            storage.purgeTempDirectory()
        }
        for assetID in album.assetIDs {
            if let asset = try? storage.loadCodable(MediaAsset.self, name: "asset.\(assetID)", albumID: id) {
                storage.secureDelete(asset: asset)
            }
        }
        try? crypto.destroyAlbumKey(id)
        albums.removeAll { $0.id == id }
        sessions = sessions.filter { $0.value.albumID != id }
        persist()
    }
}
