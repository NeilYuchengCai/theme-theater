import SwiftUI
import AVFoundation
import UIKit

/// 主题游玩页：卧室私密任务，真实执行（倒计时 + 语音 + 拍摄 + 剧情选择 + 自动晋升）。
/// 所有影像经 VideoPipeline 加密写入相册，按 族→主题→时间戳 归档。
struct ThemePlayView: View {
    @EnvironmentObject var engine: GameEngine
    let theme: ThemeDefinition
    let onExit: () -> Void

    @State private var session: PlaySession?
    @State private var currentTaskIndex = 0
    @State private var countdown: Int = 0
    @State private var timer: Timer?
    @State private var running = false
    @State private var showWardrobe = false
    @State private var showCamera = false
    @State private var eventPrompt: String?
    @State private var notice = ""
    @State private var promotion: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                if let s = session {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            storyCard(s)
                            statsCard(s)
                            rankLadder(s)
                            if currentTaskIndex < tasks.count {
                                taskCard(tasks[currentTaskIndex], s)
                            } else {
                                completionCard(s)
                            }
                            nudeCard(s)
                            eventLogCard(s)
                            if !notice.isEmpty {
                                Text(notice).font(.caption).foregroundColor(Theme.accent2)
                            }
                        }
                        .padding(20)
                    }
                } else {
                    ProgressView().foregroundColor(Theme.text)
                }
            }
            .navigationTitle(theme.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("离开") { leave() }.foregroundColor(Theme.text2)
                }
            }
            .sheet(isPresented: $showWardrobe) {
                WardrobeView(onDismiss: { showWardrobe = false })
            }
            .sheet(isPresented: $showCamera) {
                CameraCaptureView(albumID: session?.albumID ?? "") { assetID in
                    if let id = assetID, let s = session {
                        engine.registerAsset(id, in: s.albumID)
                        notice = "影像已加密归档"
                    }
                    showCamera = false
                }
            }
            .alert("剧情事件", isPresented: Binding(
                get: { eventPrompt != nil },
                set: { if !$0 { eventPrompt = nil } }
            )) {
                if let e = eventPrompt {
                    Button("服从") { resolve(e, 0) }
                    Button("试探") { resolve(e, 1) }
                    Button("抗拒") { resolve(e, 2) }
                }
            } message: {
                Text(eventPrompt ?? "")
            }
            .alert("晋升", isPresented: Binding(
                get: { promotion != nil },
                set: { if !$0 { promotion = nil } }
            )) {
                Button("继续") { promotion = nil }
            } message: {
                Text(promotion ?? "")
            }
        }
        .onAppear { startIfNeeded() }
        .onDisappear { timer?.invalidate(); GuidanceManager.shared.stop() }
    }

    private var tasks: [GameTask] { guard let s = session else { return [] }; return engine.tasks(for: s) }

    private func startIfNeeded() {
        guard session == nil else { return }
        do { session = try engine.startSession(theme: theme) }
        catch { notice = "会话创建失败，请重试" }
    }

    private func leave() {
        if let s = session { engine.abandon(sessionID: s.id) }
        onExit()
    }

    // MARK: - 剧情开场

    private func storyCard(_ s: PlaySession) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("剧情 · 第 \(s.roundIndex + 1) 幕", systemImage: "book.fill")
                .font(.caption).foregroundColor(Theme.accent2)
            Text(theme.intro).font(.body).foregroundColor(Theme.text)
            Text("本局 \(s.caption) · 专属机制：\(theme.signature) · 结局候选：\(theme.endings.count) 种")
                .font(.caption2).foregroundColor(Theme.text2)
        }
        .padding(16).cardBackground()
    }

    // MARK: - 属性与位阶

    private func statsCard(_ s: PlaySession) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("当前位阶：\(rankLabel(s))", systemImage: "crown.fill")
                    .font(.subheadline.bold()).foregroundColor(Theme.accent2)
                Spacer()
                Text("深度 D\(s.depth)/D\(theme.maxDepth)")
                    .font(.caption).foregroundColor(Theme.text2)
            }
            statBar("服从度", s.obedience, Theme.success)
            statBar("羞耻值", s.shame, Theme.danger)
            statBar(theme.signature, s.signatureValue, Theme.accent)
            Text("服从度与专属值同时 ≥70 自动晋升（满 70 重置为 50 继续累积）")
                .font(.caption2).foregroundColor(Theme.text2)
        }
        .padding(16).cardBackground()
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

    private func rankLadder(_ s: PlaySession) -> some View {
        let current = s.rankIndex
        return VStack(alignment: .leading, spacing: 8) {
            Text("位阶阶梯 · 上行 \(theme.upRanks.count) 级 / 下行 \(theme.downRanks.count) 级")
                .font(.caption).foregroundColor(Theme.text2)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(theme.upRanks.enumerated()), id: \.offset) { idx, name in
                        Text(name).font(.caption2)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(idx == current ? Theme.accent : Theme.surface2)
                            .foregroundColor(idx == current ? Theme.bg : Theme.text2)
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(14).cardBackground()
    }

    private func rankLabel(_ s: PlaySession) -> String {
        guard let t = ThemeCatalog.fullTheme(id: s.themeID) else { return "—" }
        if s.rankIndex >= 0 {
            let i = min(s.rankIndex, t.upRanks.count - 1)
            return t.upRanks[i]
        } else {
            let i = min(abs(s.rankIndex), t.downRanks.count)
            return t.downRanks[t.downRanks.count - i]
        }
    }

    // MARK: - 任务执行

    private func taskCard(_ task: GameTask, _ s: PlaySession) -> some View {
        let done = s.completedTaskIDs.contains(task.id)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("卧室 · 私密", systemImage: "bed.double")
                    .font(.caption).foregroundColor(Theme.accent2)
                Spacer()
                Text("D\(task.minDepth) · \(task.kind.rawValue)").font(.caption2).foregroundColor(Theme.text2)
            }
            Text("第 \(currentTaskIndex + 1) / \(tasks.count) 项 · \(task.title)")
                .font(.headline).foregroundColor(Theme.text)
            Text(task.instruction).font(.body).foregroundColor(Theme.text2)

            if task.needsTimer {
                HStack {
                    Image(systemName: running ? "timer" : "clock")
                        .foregroundColor(running ? Theme.accent : Theme.text2)
                    Text(running ? "执行中 · 剩余 \(countdown) 秒" : "待开始 · 预计 \(task.estimatedMinutes) 分钟")
                        .font(.subheadline.monospacedDigit()).foregroundColor(Theme.text)
                    Spacer()
                    if running {
                        Button("中止") { stopTimer() }.foregroundColor(Theme.danger)
                    }
                }
            }

            if done {
                Label("本项已完成并计入服从度", systemImage: "checkmark.circle.fill")
                    .font(.caption).foregroundColor(Theme.success)
            }

            HStack(spacing: 12) {
                if !running {
                    Button { beginTask(task) } label: {
                        Label("开始执行", systemImage: "play.circle.fill").primaryButton()
                    }
                } else {
                    Button { finishTask(task) } label: {
                        Label("完成并记账", systemImage: "checkmark.seal.fill").primaryButton()
                    }
                }
                Button { showCamera = true } label: {
                    Label("拍摄", systemImage: "camera.fill").foregroundColor(Theme.accent2)
                        .frame(minHeight: 44)
                }
                if task.kind == .wear || task.kind == .nude {
                    Button { showWardrobe = true } label: {
                        Label("衣着", systemImage: "tshirt").foregroundColor(Theme.accent2)
                            .frame(minHeight: 44)
                    }
                }
            }
            if task.kind == .wear || task.kind == .nude {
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
            }
        }
        .padding(16).cardBackground()
    }

    private func beginTask(_ task: GameTask) {
        GuidanceManager.shared.speak(task.instruction)
        if task.needsTimer {
            countdown = task.holdSeconds
            running = true
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
                if countdown > 0 { countdown -= 1 }
                else { t.invalidate(); running = false; GuidanceManager.shared.stop() }
            }
        } else {
            running = true
        }
    }

    private func stopTimer() {
        timer?.invalidate(); running = false
        GuidanceManager.shared.stop()
        notice = "已中止本项计时"
    }

    private func finishTask(_ task: GameTask) {
        guard let s = session else { return }
        timer?.invalidate(); running = false
        GuidanceManager.shared.stop()
        _ = engine.completeTask(id: task.id, in: s.id)
        var updated = engine.session(id: s.id)!

        // 剧情事件：每 2 项触发一次两难选择
        if let e = engine.pendingEvent(in: s.id) { eventPrompt = e }

        // 自动晋升
        let (ok, rank) = engine.evaluatePromotion(in: s.id)
        if ok { promotion = "服从与表现达标，晋升为「\(rank)」" }

        updated = engine.session(id: s.id)!
        session = updated

        if currentTaskIndex + 1 >= tasks.count {
            engine.finish(sessionID: s.id)
            session = engine.session(id: s.id)
        } else {
            currentTaskIndex += 1
        }
    }

    // MARK: - 剧情选择

    private func resolve(_ event: String, _ option: Int) {
        guard let s = session else { return }
        session = engine.chooseEvent(event, option: option, in: s.id)
        eventPrompt = nil
        notice = "剧情已推进：\(["服从", "试探", "抗拒"][option])"
    }

    // MARK: - 全裸进度

    private func nudeCard(_ s: PlaySession) -> some View {
        let remaining = s.wardrobe.filter { $0.isWorn && !s.removedSlotIDs.contains($0.id) }
        let nude = engine.isFullyNude(s)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(nude ? "已全裸 · 进入深度状态" : "衣着进度", systemImage: nude ? "sparkles" : "tshirt")
                    .font(.subheadline.bold()).foregroundColor(nude ? Theme.accent : Theme.text2)
                Spacer()
                Text("剩余 \(remaining.count) 层").font(.caption).foregroundColor(Theme.text2)
            }
            if !remaining.isEmpty {
                Text("尚未褪下：" + remaining.map { $0.name }.joined(separator: "、"))
                    .font(.caption).foregroundColor(Theme.text2)
            }
            if nude {
                Text("全裸任务已解锁：可开始审视 / 定格 / 羞耻值加成的深度任务。")
                    .font(.caption).foregroundColor(Theme.accent2)
            }
        }
        .padding(14).cardBackground()
    }

    private func eventLogCard(_ s: PlaySession) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("剧情记录").font(.caption).foregroundColor(Theme.text2)
            if s.eventLog.isEmpty {
                Text("尚未触发事件").font(.caption2).foregroundColor(Theme.text2)
            } else {
                ForEach(Array(s.eventLog.suffix(5).enumerated()), id: \.offset) { _, e in
                    Text("• \(e)").font(.caption2).foregroundColor(Theme.text2)
                }
            }
        }
        .padding(14).cardBackground()
    }

    // MARK: - 完成

    private func completionCard(_ s: PlaySession) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("本局完成", systemImage: "checkmark.seal.fill")
                .font(.title3.bold()).foregroundColor(Theme.success)
            Text("位阶：\(rankLabel(s)) · 服从度 \(s.obedience) · \(theme.signature) \(s.signatureValue)")
                .font(.subheadline).foregroundColor(Theme.text)
            Text("触发事件：\(s.eventLog.joined(separator: "、"))")
                .font(.caption).foregroundColor(Theme.accent2)
            Text("影像已加密存入相册，按族 / 主题 / 时间戳归档。")
                .font(.caption).foregroundColor(Theme.text2)
            Button { onExit() } label: { Text("返回首页").primaryButton() }
        }
        .padding(16).cardBackground()
    }
}

// MARK: - 拍摄视图（封装现有 VideoCaptureSession，加密存盘）

import SwiftUI

struct CameraCaptureView: View {
    @StateObject private var capture = VideoCaptureSession()
    let albumID: String
    let onDone: (String?) -> Void
    @State private var notice = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                CameraPreview(session: capture).ignoresSafeArea()
                VStack {
                    Spacer()
                    if !notice.isEmpty {
                        Text(notice).font(.caption).foregroundColor(.white)
                            .padding(8).background(Color.black.opacity(0.6))
                            .clipShape(Capsule())
                    }
                    HStack(spacing: 40) {
                        Button("切换") { capture.switchCamera() }.foregroundColor(.white)
                        Button {
                            capture.captureStill { data in
                                guard let data = data else {
                                    DispatchQueue.main.async { notice = "拍摄失败" }
                                    return
                                }
                                do {
                                    let asset = try VideoPipeline.shared.savePhoto(data: data, albumID: albumID, checkItemID: nil)
                                    DispatchQueue.main.async { onDone(asset.id) }
                                } catch {
                                    DispatchQueue.main.async { notice = "保存失败" }
                                }
                            }
                        } label: {
                            Image(systemName: "circle.fill").font(.system(size: 64))
                                .foregroundColor(.white).overlay(Circle().stroke(Color.gray, lineWidth: 3).frame(width: 76, height: 76))
                        }
                        Button("关闭") { onDone(nil) }.foregroundColor(.white)
                    }
                    .padding(.bottom, 30)
                }
            }
            .onAppear { capture.configure(); capture.startPreview() }
            .onDisappear { capture.stopPreview() }
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: VideoCaptureSession
    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        let layer = session.previewLayer ?? AVCaptureVideoPreviewLayer(session: session.session)
        layer.frame = v.bounds
        layer.videoGravity = .resizeAspectFill
        v.layer.addSublayer(layer)
        session.previewLayer = layer
        return v
    }
    func updateUIView(_ uiView: UIView, context: Context) {
        session.previewLayer?.frame = uiView.bounds
    }
}
