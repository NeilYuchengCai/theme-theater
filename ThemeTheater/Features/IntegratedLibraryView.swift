import SwiftUI

/// 综合相册：族 → 主题 → 时间戳 三级结构，展示全部主题的所有影像。
/// 影像保持 AES-256-GCM 加密，仅播放时按需解密到内存。
struct IntegratedLibraryView: View {
    @EnvironmentObject var engine: GameEngine
    let onExit: () -> Void
    @State private var expandedFamily: ThemeFamily?
    @State private var expandedTheme: String?

    private let storage = StorageManager.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if engine.hierarchy().isEmpty {
                        emptyState
                    } else {
                        ForEach(engine.hierarchy(), id: \.family) { group in
                            familySection(group)
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("综合相册")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("返回") { onExit() }.foregroundColor(Theme.text2)
                        .accessibilityLabel("返回首页")
                }
            }
        }
    }

    private var header: some View {
        let total = engine.albums.reduce(0) { $0 + $1.assetIDs.count }
        return VStack(alignment: .leading, spacing: 6) {
            Text("全部影像").font(.largeTitle.bold()).foregroundColor(Theme.text)
            Text("\(engine.albums.count) 次游玩 · \(total) 份影像 · AES-256-GCM 加密")
                .font(.subheadline).foregroundColor(Theme.text2)
            Text("先按族分，再按主题，最后按游玩时间戳。密钥仅在本机钥匙串。")
                .font(.caption).foregroundColor(Theme.text2)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "photo.stack").font(.system(size: 48)).foregroundColor(Theme.text2)
            Text("还没有影像").font(.headline).foregroundColor(Theme.text)
            Text("进入任意主题完成一次游玩后，影像会自动归档到这里。")
                .font(.caption).foregroundColor(Theme.text2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(40).cardBackground()
    }

    private func familySection(_ group: (family: ThemeFamily, themes: [(theme: ThemeDefinition, albums: [PlayAlbum])])) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                expandedFamily = expandedFamily == group.family ? nil : group.family
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: group.family.icon).foregroundColor(Theme.accent2)
                    Text(group.family.displayName).font(.headline).foregroundColor(Theme.text)
                    Spacer()
                    let count = group.themes.reduce(0) { $0 + $1.albums.count }
                    Text("\(count) 次").font(.caption).foregroundColor(Theme.text2)
                    Image(systemName: expandedFamily == group.family ? "chevron.down" : "chevron.right")
                        .foregroundColor(Theme.text2)
                }
                .padding(14).frame(minHeight: 48)
                .background(Theme.surface).clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .accessibilityLabel("展开主题族 \(group.family.displayName)")

            if expandedFamily == group.family {
                ForEach(group.themes, id: \.theme.id) { item in
                    themeSection(item)
                }
            }
        }
    }

    private func themeSection(_ item: (theme: ThemeDefinition, albums: [PlayAlbum])) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                expandedTheme = expandedTheme == item.theme.id ? nil : item.theme.id
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: item.theme.icon)
                        .foregroundColor(Color(uiColor: UIColor(hex: item.theme.accentHex)))
                    Text(item.theme.name).font(.subheadline.bold()).foregroundColor(Theme.text)
                    Spacer()
                    Text("\(item.albums.count) 次").font(.caption).foregroundColor(Theme.text2)
                    Image(systemName: expandedTheme == item.theme.id ? "chevron.down" : "chevron.right")
                        .foregroundColor(Theme.text2)
                }
                .padding(12).frame(minHeight: 44)
                .background(Theme.surface2).clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .accessibilityLabel("展开主题 \(item.theme.name)")

            if expandedTheme == item.theme.id {
                ForEach(item.albums) { album in
                    albumRow(album)
                }
            }
        }
        .padding(.leading, 12)
    }

    private func albumRow(_ album: PlayAlbum) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.shield").foregroundColor(Theme.success)
            VStack(alignment: .leading, spacing: 2) {
                Text(album.caption).font(.subheadline).foregroundColor(Theme.text)
                Text("\(album.assetIDs.count) 份影像 · 时间戳归档")
                    .font(.caption2).foregroundColor(Theme.text2)
            }
            Spacer()
            Button {
                engine.deleteAlbum(id: album.id)
            } label: {
                Image(systemName: "trash").foregroundColor(Theme.danger)
            }
            .frame(minWidth: 44, minHeight: 44)
            .accessibilityLabel("删除相册 \(album.caption)")
        }
        .padding(12)
        .background(Theme.surface.opacity(0.7)).clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
