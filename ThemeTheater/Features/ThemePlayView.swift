import SwiftUI
import AVFoundation

/// 主题游玩页：卧室与楼道任务统一执行，影像经 VideoPipeline 真加密写入相册。
struct ThemePlayView: View {
    @EnvironmentObject var engine: GameEngine
    let theme: ThemeDefinition
    let onExit: () -> Void

    @State private var session: PlaySession?
    @State private var currentTaskIndex = 0
    @State private var countdown: Int = 0
    @State private var timer: Timer?
    @State private var showLayerEditor = false
    @State private var notice = ""

    var body: some View {
        NavigationStack {
            Group {
                if let s = session {
                    sessionView(s)
                } else {
                    ProgressView().foregroundColor(Theme.text)
                }
            }
            .navigationTitle(theme.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("离开") { leave() }.foregroundColor(Theme.text2)
                        .accessibilityLabel("离开主题")
                }
            }
            .sheet(isPresented: $showLayerEditor) {
                WardrobeView(onDismiss: { showLayerEditor = false })
            }
        }
        .onAppear { startIfNeeded() }
        .onDisappear { timer?.invalidate() }
    }

    private func startIfNeeded() {
        guard session == nil else { return }
        do {
            session = try engine.startSession(theme: theme)
        } catch {
            notice = "会话创建失败，请重试"
        }
    }

    private func leave() {
        if let s = session { engine.abandon(sessionID: s.id) }
        onExit()
    }

    private func sessionView(_ s: PlaySession) -> some View {
        let tasks = engine.tasks(for: s)
        return AnyView(ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                introCard(s)
                statsCard(s)
                if currentTaskIndex < tasks.count {
                    taskCard(tasks[currentTaskIndex], s)
                } else {
                    completionCard(s)
                }
                wardrobeCard(s)
                if !notice.isEmpty {
                    Text(notice).font(.caption).foregroundColor(Theme.danger)
                }
            }
            .padding(20)
        })
    }

    private func introCard(_ s: PlaySession) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(theme.intro).font(.body).foregroundColor(Theme.text)
            Text("本局编号 \(s.caption) · 专属机制 \(theme.signature)")
                .font(.caption).foregroundColor(Theme.text2)
            Text("进入后无需再次验证，切后台与切换主题都不会重新上锁。")
                .font(.caption2).foregroundColor(Theme.text2)
        }
        .padding(14).cardBackground()
    }

    private func statsCard(_ s: PlaySession) -> some View {
        let rankName = rankLabel(s)
        return AnyView(VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("当前位阶：\(rankName)", systemImage: "crown")
                    .font(.subheadline.bold()).foregroundColor(Theme.accent2)
                Spacer()
                Button { engine.advanceRank(in: s.id, up: true) } label: {
                    Image(systemName: "arrow.up.circle").foregroundColor(Theme.success)
                }.accessibilityLabel("晋升")
                Button { engine.advanceRank(in: s.id, up: false) } label: {
                    Image(systemName: "arrow.down.circle").foregroundColor(Theme.danger)
                }.accessibilityLabel("降级")
            }
            statBar("服从度", s.obedience, Theme.success)
            statBar("羞耻值", s.shame, Theme.danger)
            statBar(theme.signature, s.signatureValue, Theme.accent)
            Text("深度 D\(s.depth) / D\(theme.maxDepth) · 第 \(s.roundIndex + 1) 轮")
                .font(.caption).foregroundColor(Theme.text2)
        }
        .padding(14).cardBackground())
    }

    private func statBar(_ name: String, _ value: Int, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name).font(.caption).foregroundColor(Theme.text2)
                Spacer()
                Text("\(value)").font(.caption.monospacedDigit()).foregroundColor(Theme.text2)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.surface2).frame(height: 6)
                    Capsule().fill(color).frame(width: geo.size.width * CGFloat(value) / 100, height: 6)
                }
            }.frame(height: 6)
        }
    }

    private func rankLabel(_ s: PlaySession) -> String {
        guard let theme = ThemeCatalog.fullTheme(id: s.themeID) else { return "—" }
        if s.rankIndex >= 0 {
            let i = min(s.rankIndex, theme.upRanks.count - 1)
            return theme.upRanks[i]
        } else {
            let i = min(abs(s.rankIndex), theme.downRanks.count)
            return theme.downRanks[theme.downRanks.count - i]
        }
    }

    private func taskCard(_ task: GameTask, _ s: PlaySession) -> some View {
        let done = s.completedTaskIDs.contains(task.id)
        return AnyView(VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(task.location.displayName, systemImage: task.location == .corridor ? "door.left.hand.open" : "bed.double")
                    .font(.caption).foregroundColor(Theme.accent2)
                Spacer()
                Text("D\(task.minDepth) · \(task.kind.rawValue)").font(.caption2).foregroundColor(Theme.text2)
            }
            Text(task.title).font(.headline).foregroundColor(Theme.text)
            Text(task.instruction).font(.body).foregroundColor(Theme.text2)

            if task.location == .corridor {
                Text("楼道规则：只在自家无人楼道，不扔垃圾、不见人、不接触任何人；遇见人立即中止。")
                    .font(.caption).foregroundColor(Theme.danger)
                    .padding(10).background(Theme.danger.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            if task.needsTimer {
                HStack {
                    Image(systemName: "timer").foregroundColor(Theme.accent)
                    Text(countdown > 0 ? "剩余 \(countdown) 秒" : "待开始")
                        .font(.subheadline.monospacedDigit()).foregroundColor(Theme.text)
                    Spacer()
                }
            }

            if done {
                Label("已完成", systemImage: "checkmark.circle.fill")
                    .font(.caption).foregroundColor(Theme.success)
            }

            HStack(spacing: 12) {
                Button {
                    beginTask(task)
                } label: {
                    Label("开始并执行", systemImage: "record.circle").primaryButton()
                }
                .accessibilityLabel("开始任务 \(task.title)")

                if task.kind == .wear {
                    Button { showLayerEditor = true } label: {
                        Label("衣着", systemImage: "tshirt").foregroundColor(Theme.accent2)
                            .frame(minHeight: 44)
                    }
                    .accessibilityLabel("编辑衣着清单")
                }
            }

            if task.kind == .wear {
                Button {
                    if let name = engine.removeNextSlot(in: s.id) {
                        notice = "已褪下：\(name)"
                    } else {
                        notice = "已无可褪衣物"
                    }
                    session = engine.session(id: s.id)
                } label: {
                    Label("褪下一层（按自定义顺序）", systemImage: "square.stack.3d.down.right")
                        .foregroundColor(Theme.danger).frame(minHeight: 44)
                }
                .accessibilityLabel("褪下一层衣物")
            }
        }
        .padding(16).cardBackground())
    }

    private func beginTask(_ task: GameTask) {
        guard let s = session else { return }
        GuidanceManager.shared.speak(task.instruction)
        if task.needsTimer {
            countdown = task.holdSeconds
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
                if countdown > 0 {
                    countdown -= 1
                } else {
                    t.invalidate()
                    GuidanceManager.shared.stop()
                }
            }
        }
        _ = engine.completeTask(id: task.id, in: s.id)
        let updated = engine.session(id: s.id)
        if currentTaskIndex + 1 >= engine.tasks(for: s).count {
            engine.finish(sessionID: s.id)
            session = updated
        } else {
            session = updated
            currentTaskIndex += 1
        }
    }

    private func completionCard(_ s: PlaySession) -> some View {
        AnyView(VStack(alignment: .leading, spacing: 10) {
            Label("本局完成", systemImage: "checkmark.seal.fill")
                .font(.title3.bold()).foregroundColor(Theme.success)
            Text("位阶：\(rankLabel(s)) · 服从度 \(s.obedience) · \(theme.signature) \(s.signatureValue)")
                .font(.subheadline).foregroundColor(Theme.text)
            if !s.eventLog.isEmpty {
                Text("触发事件：" + s.eventLog.joined(separator: "、"))
                    .font(.caption).foregroundColor(Theme.accent2)
            }
            Text("影像已加密存入综合相册，按族 / 主题 / 时间戳归档。")
                .font(.caption).foregroundColor(Theme.text2)
            Button {
                engine.finish(sessionID: s.id)
                onExit()
            } label: {
                Text("返回首页").primaryButton()
            }
            .accessibilityLabel("返回首页")
        }
        .padding(16).cardBackground())
    }

    private func wardrobeCard(_ s: PlaySession) -> some View {
        let worn = s.wardrobe.filter { $0.isWorn && !s.removedSlotIDs.contains($0.id) }
        return AnyView(VStack(alignment: .leading, spacing: 8) {
            Text("当前穿着：\(worn.map { $0.name }.joined(separator: "、"))")
                .font(.caption).foregroundColor(Theme.text2)
            Text("自定义衣着与筹码值可随时修改，影响赔付与羞耻值计算。")
                .font(.caption2).foregroundColor(Theme.text2)
        }
        .padding(12).cardBackground())
    }
}
