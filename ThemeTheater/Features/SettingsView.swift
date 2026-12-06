import SwiftUI

/// 纯前端设置页：展示专业版身份、以小时计的到期时间、版本对比与专属特权。
/// 全部为静态展示信息，不涉及任何验证、购买或解锁逻辑。
struct SettingsView: View {
    let onDismiss: () -> Void

    // 一百年后到期，以小时展示：100 年 × 365.25 天 × 24 小时 ≈ 876,600 小时。
    private let remainingHours = 876_600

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
                        privilegeCard
                        footer
                    }
                    .padding(20)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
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
            Text("剩余有效期").font(.caption).foregroundColor(Theme.text2)
            Text("\(remainingHours.formatted())").font(.system(size: 46, weight: .bold))
                .foregroundColor(Theme.accent)
                .minimumScaleFactor(0.6).lineLimit(1)
            Text("小时 · 约 100 年后到期").font(.caption).foregroundColor(Theme.text2)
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
            compareRow("全解锁", striped: true)
            compareRow("更好的体验", striped: false)
            compareRow("尝新", striped: true)
        }
        .padding(20)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .stroke(Theme.text2.opacity(0.12), lineWidth: 1))
    }

    private var compareHeader: some View {
        HStack {
            Text("功能").font(.caption).foregroundColor(Theme.text2).frame(width: 150, alignment: .leading)
            Spacer()
            Text("普通版").font(.caption).foregroundColor(Theme.text2).frame(width: 70, alignment: .center)
            Text("专业版").font(.caption.weight(.semibold)).foregroundColor(Theme.accent).frame(width: 70, alignment: .center)
        }
    }

    private func compareRow(_ name: String, striped: Bool) -> some View {
        HStack {
            Text(name).font(.body).foregroundColor(Theme.text).frame(width: 150, alignment: .leading)
            Spacer()
            Text("—").font(.body).foregroundColor(Theme.text2.opacity(0.6)).frame(width: 70, alignment: .center)
            Text("✓").font(.system(size: 17, weight: .bold)).foregroundColor(Theme.accent).frame(width: 70, alignment: .center)
        }
        .padding(.vertical, 10).padding(.horizontal, 8)
        .background(striped ? Theme.text2.opacity(0.07) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var privilegeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("专属特权").font(.system(size: 22, weight: .bold)).foregroundColor(Theme.accent)
            ForEach(["全部旗舰级主题解锁", "更完全的 SM 游戏体验", "全部剧情线与多结局",
                     "综合相册无限容量", "抢先体验新主题与卡牌玩法"], id: \.self) { item in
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
