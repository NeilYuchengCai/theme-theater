import SwiftUI
import UIKit

/// 应用图标方案：name 为 Info.plist 中 alternate icon 名，nil 表示主图标。
struct IconOption: Identifiable {
    let id: String        // alternate icon name；"__primary__" 代表默认主图标
    let name: String
    let imageName: String
    let altName: String?  // nil = 主图标
}

/// 专业版特权：在 App 内直接切换应用图标，无需重装。
struct IconPickerView: View {
    @State private var currentAlt: String? = UIApplication.shared.alternateIconName
    @State private var showError = false
    @State private var errorMessage = ""

    private let options: [IconOption] = [
        IconOption(id: "__primary__", name: "OBSIDIAN", imageName: "Icon-obsidian", altName: nil),
        IconOption(id: "Icon-crimson", name: "CRIMSON", imageName: "Icon-crimson", altName: "Icon-crimson"),
        IconOption(id: "Icon-sapphire", name: "SAPPHIRE", imageName: "Icon-sapphire", altName: "Icon-sapphire"),
        IconOption(id: "Icon-emerald", name: "EMERALD", imageName: "Icon-emerald", altName: "Icon-emerald"),
        IconOption(id: "Icon-amethyst", name: "AMETHYST", imageName: "Icon-amethyst", altName: "Icon-amethyst"),
        IconOption(id: "Icon-platinum", name: "PLATINUM", imageName: "Icon-platinum", altName: "Icon-platinum")
    ]

    private func isCurrent(_ opt: IconOption) -> Bool {
        (opt.altName == nil && currentAlt == nil) || (opt.altName != nil && opt.altName == currentAlt)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("应用图标").font(.system(size: 22, weight: .bold)).foregroundColor(Theme.text)
                Spacer()
                Text("✓ 专业版特权").font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.accent)
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Theme.accent.opacity(0.14))
                    .clipShape(Capsule())
            }
            Text("专业版可随时切换图标，无需重装").font(.caption).foregroundColor(Theme.text2)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(options) { opt in
                    Button {
                        switchIcon(opt)
                    } label: {
                        VStack(spacing: 8) {
                            if let img = UIImage(named: opt.imageName) {
                                Image(uiImage: img)
                                    .resizable().scaledToFit()
                                    .frame(width: 72, height: 72)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16)
                                        .stroke(isCurrent(opt) ? Theme.accent : Theme.text2.opacity(0.2),
                                                lineWidth: isCurrent(opt) ? 3 : 1))
                            } else {
                                RoundedRectangle(cornerRadius: 16).fill(Theme.surface)
                                    .frame(width: 72, height: 72)
                            }
                            Text(opt.name).font(.caption)
                                .foregroundColor(isCurrent(opt) ? Theme.accent : Theme.text2)
                            if isCurrent(opt) {
                                Text("使用中").font(.caption2).foregroundColor(Theme.accent)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .accessibilityLabel("切换图标为 \(opt.name)")
                }
            }
        }
        .padding(20)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .stroke(Theme.accent.opacity(0.35), lineWidth: 1))
        .alert("图标切换失败", isPresented: $showError) {
            Button("好", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }

    private func switchIcon(_ opt: IconOption) {
        // 注意：supportsAlternateIcons 在模拟器上恒为 false，但真机装签名 App 后为 true。
        // 这里不预先拦截，直接调用 setAlternateIconName，由系统给出真实结果。
        UIApplication.shared.setAlternateIconName(opt.altName) { error in
            DispatchQueue.main.async {
                if let error = error {
                    errorMessage = "切换失败：\(error.localizedDescription)\n请在真机（非模拟器）使用，并确保 App 已签名安装。"
                    showError = true
                } else {
                    currentAlt = opt.altName
                }
            }
        }
    }
}
