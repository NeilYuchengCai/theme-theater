import SwiftUI

enum GamePhase {
    case entryGate, home, play, library, settings
}

/// 新版根视图：只在 App 启动时验证一次，进入后不再做任何密码。
/// 切后台、切换主题、进出游玩与相册都不再重新上锁。
struct GameRootView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var engine: GameEngine
    @State private var phase: GamePhase = .entryGate
    @State private var showTheme: ThemeDefinition?

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            switch phase {
            case .entryGate:
                AppEntryGateView {
                    withAnimation { phase = .home }
                }
            case .home:
                GameHomeView(
                    onPlay: { theme in
                        showTheme = theme
                        withAnimation { phase = .play }
                    },
                    onLibrary: { withAnimation { phase = .library } },
                    onSettings: { withAnimation { phase = .settings } }
                )
            case .settings:
                SettingsView(onDismiss: { withAnimation { phase = .home } })
            case .play:
                if let theme = showTheme {
                    ThemePlayView(theme: theme, onExit: {
                        withAnimation { phase = .home; showTheme = nil }
                    })
                } else {
                    GameHomeView(onPlay: { _ in }, onLibrary: { phase = .library }, onSettings: { phase = .settings })
                }
            case .library:
                IntegratedLibraryView(onExit: { withAnimation { phase = .home } })
            }
        }
        // 注意：这里刻意不监听 didEnterBackground。按需求，进入后不再做任何密码验证。
    }
}

// MARK: - 首页：族 / 主题 / 旗舰

struct GameHomeView: View {
    @EnvironmentObject var engine: GameEngine
    let onPlay: (ThemeDefinition) -> Void
    let onLibrary: () -> Void
    let onSettings: () -> Void
    @State private var selectedFamily: ThemeFamily = .hierarchy
    @State private var showWardrobe = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    flagshipStrip
                    familyPicker
                    themeList
                    libraryEntry
                }
                .padding(20)
            }
            .navigationTitle("主题剧场")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        showWardrobe = true
                    } label: {
                        Image(systemName: "tshirt")
                            .foregroundColor(Theme.accent)
                    }
                    .accessibilityLabel("设置衣着清单")
                    Button(action: onSettings) {
                        Image(systemName: "gearshape.fill")
                            .foregroundColor(Theme.accent)
                    }
                    .accessibilityLabel("打开设置")
                }
            }
            .sheet(isPresented: $showWardrobe) {
                WardrobeView(onDismiss: { showWardrobe = false })
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("沉浸式主题剧场").font(.largeTitle.bold()).foregroundColor(Theme.text)
            Text("\(ThemeCatalog.complete.count) 个主题 · \(ThemeCatalog.flagships.count) 个旗舰 · 全部本机加密")
                .font(.subheadline).foregroundColor(Theme.text2)
        }
        .padding(.top, 8)
    }

    private var flagshipStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("旗舰主题 · 双线等级 + 顶级剧情", systemImage: "sparkles")
                .font(.headline).foregroundColor(Theme.accent2)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(ThemeCatalog.flagships) { theme in
                        Button { onPlay(theme) } label: { FlagshipCard(theme: theme) }
                            .accessibilityLabel("进入旗舰主题 \(theme.name)")
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var familyPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("主题族").font(.headline).foregroundColor(Theme.text)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(ThemeFamily.allCases) { family in
                    Button {
                        selectedFamily = family
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: family.icon).foregroundColor(
                                family == selectedFamily ? .white : Theme.accent
                            )
                            Text(family.displayName).font(.subheadline)
                                .foregroundColor(family == selectedFamily ? .white : Theme.text)
                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .frame(minHeight: 44)
                        .background(family == selectedFamily ? Theme.accent.opacity(0.8) : Theme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .accessibilityLabel("选择主题族 \(family.displayName)")
                }
            }
        }
    }

    private var themeList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(selectedFamily.displayName) · 主题").font(.headline).foregroundColor(Theme.text)
            ForEach(ThemeCatalog.themes(in: selectedFamily)) { theme in
                Button { onPlay(theme) } label: { ThemeRow(theme: theme) }
                    .accessibilityLabel("进入主题 \(theme.name)")
            }
        }
    }

    private var libraryEntry: some View {
        Button(action: onLibrary) {
            HStack(spacing: 12) {
                Image(systemName: "photo.stack.fill").font(.title2).foregroundColor(Theme.accent2)
                VStack(alignment: .leading, spacing: 4) {
                    Text("综合相册").font(.subheadline.bold()).foregroundColor(Theme.text)
                    Text("族 → 主题 → 时间戳，全部影像分类归档").font(.caption).foregroundColor(Theme.text2)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(Theme.text2)
            }
            .padding(14).background(Theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .frame(minHeight: 56)
        }
        .accessibilityLabel("打开综合相册")
    }
}

struct FlagshipCard: View {
    let theme: ThemeDefinition
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(uiColor: UIColor(hex: theme.accentHex)).opacity(0.85))
                    .frame(width: 44, height: 44)
                Image(systemName: theme.icon).foregroundColor(.white)
            }
            Text(theme.name).font(.subheadline.bold()).foregroundColor(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Text(theme.subtitle).font(.caption2).foregroundColor(Theme.text2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(width: 150, alignment: .leading)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(uiColor: UIColor(hex: theme.accentHex)).opacity(0.5), lineWidth: 1))
    }
}

struct ThemeRow: View {
    let theme: ThemeDefinition
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: theme.icon).font(.title3)
                .foregroundColor(Color(uiColor: UIColor(hex: theme.accentHex)))
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 4) {
                Text(theme.name).font(.subheadline.bold()).foregroundColor(Theme.text)
                Text(theme.subtitle).font(.caption).foregroundColor(Theme.text2)
                Text("专属机制：\(theme.signature) · \(theme.rankCount) 级位阶 · \(theme.tasks.count) 任务")
                    .font(.caption2).foregroundColor(Theme.text2)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundColor(Theme.text2)
        }
        .padding(14)
        .frame(minHeight: 64)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
