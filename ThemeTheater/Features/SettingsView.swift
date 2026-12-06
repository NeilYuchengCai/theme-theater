import SwiftUI

/// 纯前端设置页：专业版身份、秒级实时跳动的到期倒计时、版本对比与专属特权。
/// 全部为静态展示信息，不涉及任何验证、购买或解锁逻辑。
struct SettingsView: View {
    let onDismiss: () -> Void

    // 每秒触发一次，驱动倒计时真实跳动
    @State private var now = Date()
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    /// 到期锚点：固定基准 2026-01-01（北京时间）+ 100 年。
    /// 用固定基准而非「启动时刻」，保证倒计时跨启动持续递减，不会每次打开都回满。
    private let expiryDate: Date = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600) ?? .current
        let base = cal.date(from: DateComponents(year: 2026, month: 1, day: 1)) ?? Date()
        return cal.date(byAdding: DateComponents(year: 100), to: base)
            ?? Date().addingTimeInterval(100 * 365.25 * 24 * 3600)
    }()

    private var remainingSeconds: Int {
        max(0, Int(expiryDate.timeIntervalSince(now)))
    }
    private var hours: Int { remainingSeconds / 3600 }
    private var minutes: Int { (remainingSeconds % 3600) / 60 }
    private var seconds: Int { remainingSeconds % 60 }

    /// 对比表数据：普通版状态 + 专业版恒为勾选
    private let compareItems: [(name: String, free: String)] = [
        ("全解锁", "—"),
        ("更好的体验", "—"),
        ("尝新", "—"),
        ("全部主题与旗舰", "部分"),
        ("顶级剧情与多结局", "—"),
        ("更完全的 SM 游戏体验", "基础"),
        ("楼道任务与特工玩法", "—"),
        ("卡牌玩法与衣着自定义", "—"),
        ("综合相册容量", "有限"),
        ("私密日记与节律报告", "—"),
        ("定时提醒与每日签到", "基础"),
        ("抢先体验新主题", "—")
    ]

    /// 专属特权数据
    private let privileges: [String] = [
        "全部旗舰级主题解锁",
        "更完全的 SM 游戏体验",
        "全部剧情线与多结局",
        "综合相册无限容量",
        "抢先体验新主题与卡牌玩法",
        "楼道潜伏与外出任务全开",
        "衣着自定义与赌身卡牌玩法",
        "私密日记与节律报告",
        "定时提醒与每日签到",
        "跨主题称号与结局图鉴",
        "应用图标自由切换（6 款）"
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        kicker
                        titleBlock
                        proCard
                        comparisonCard
                        IconPickerView()
                        privilegeCard
                        footer
                    }
                    .padding(20)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .onReceive(timer) { now = $0 }   // 每秒刷新，秒位实时跳动
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: onDismiss) {
                        Image(systemName: "xmark.circle.fill").foregroundColor(Theme.text2)
                    }
                    .accessibilityLabel("关闭设置")
                }
            }
        }
    }

    private var kicker: some View {
        Text("SETTINGS  /  PROFESSIONAL EDITION")
            .font(.system(size: 11, weight: .semibold))
            .tracking(1.2)
            .foregroundColor(Theme.accent)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("设置").font(.system(size: 34, weight: .bold)).foregroundColor(Theme.text)
            Text("你的账号状态与专属权益").font(.subheadline).foregroundColor(Theme.text2)
        }
    }

    private var proCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Text("PRO").font(.system(size: 13, weight: .bold))
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Theme.accent)
                    .foregroundColor(Theme.bg)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                Text("专业版").font(.system(size: 26, weight: .bold)).foregroundColor(Theme.text)
                Text("● 已激活").font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.accent)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Theme.accent.opacity(0.14))
                    .clipShape(Capsule())
                Spacer(minLength: 0)
            }
            Text("专业版权益全部生效，感谢你的支持")
                .font(.subheadline).foregroundColor(Theme.text2)
            Divider().background(Theme.text2.opacity(0.25))
            Text("剩余有效期 · 实时倒计时").font(.caption).foregroundColor(Theme.text2)
            // 时 : 分 : 秒，秒位每秒真实跳动，精确到秒
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(hours.formatted()).font(.system(size: 30, weight: .bold)).foregroundColor(Theme.accent)
                    .lineLimit(1).minimumScaleFactor(0.6).monospacedDigit()
                Text("时").font(.caption).foregroundColor(Theme.text2)
                Text(String(format: "%02d", minutes)).font(.system(size: 30, weight: .bold)).foregroundColor(Theme.accent)
                Text("分").font(.caption).foregroundColor(Theme.text2)
                Text(String(format: "%02d", seconds)).font(.system(size: 30, weight: .bold)).foregroundColor(Theme.accent)
                    .monospacedDigit()
                Text("秒").font(.caption).foregroundColor(Theme.text2)
            }
            Text("小时 · 分 · 秒，每秒自动更新").font(.caption2).foregroundColor(Theme.text2.opacity(0.7))
        }
        .padding(20)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .stroke(Theme.accent.opacity(0.55), lineWidth: 1))
    }

    private var comparisonCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("版本对比").font(.system(size: 22, weight: .bold)).foregroundColor(Theme.text)
            compareHeader
            ForEach(Array(compareItems.enumerated()), id: \.offset) { idx, item in
                compareRow(item.name, free: item.free, striped: idx % 2 == 0)
            }
        }
        .padding(20)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .stroke(Theme.text2.opacity(0.12), lineWidth: 1))
    }

    private var compareHeader: some View {
        HStack {
            Text("功能").font(.caption).foregroundColor(Theme.text2).frame(maxWidth: .infinity, alignment: .leading)
            Text("普通版").font(.caption).foregroundColor(Theme.text2).frame(width: 64, alignment: .center)
            Text("专业版").font(.caption.weight(.semibold)).foregroundColor(Theme.accent).frame(width: 64, alignment: .center)
        }
    }

    private func compareRow(_ name: String, free: String, striped: Bool) -> some View {
        HStack {
            Text(name).font(.body).foregroundColor(Theme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .minimumScaleFactor(0.85).lineLimit(1)
            Text(free).font(.body).foregroundColor(Theme.text2.opacity(0.7))
                .frame(width: 64, alignment: .center)
            Text("✓").font(.system(size: 17, weight: .bold)).foregroundColor(Theme.accent)
                .frame(width: 64, alignment: .center)
        }
        .padding(.vertical, 9).padding(.horizontal, 8)
        .background(striped ? Theme.text2.opacity(0.07) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var privilegeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("专属特权").font(.system(size: 22, weight: .bold)).foregroundColor(Theme.accent)
            ForEach(privileges, id: \.self) { item in
                HStack(spacing: 10) {
                    Text("✓").foregroundColor(Theme.accent)
                    Text(item).font(.body).foregroundColor(Theme.text)
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(20)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .stroke(Theme.accent.opacity(0.35), lineWidth: 1))
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("主题剧场 · 专业版  v1.0").font(.caption.weight(.semibold)).foregroundColor(Theme.text2)
            Text("本页面为展示信息，权益在本机永久生效").font(.caption2).foregroundColor(Theme.text2.opacity(0.7))
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
