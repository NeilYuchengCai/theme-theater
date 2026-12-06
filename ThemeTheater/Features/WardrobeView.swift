import SwiftUI

/// 衣着自定义：勾选"身上有哪些"，并为每层设定筹码值。
struct WardrobeView: View {
    @EnvironmentObject var engine: GameEngine
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("今夜身上有哪些").font(.title2.bold()).foregroundColor(Theme.text)
                        Text("勾选要穿在身上的层，并设定每层筹码值。清单即赌注清单。")
                            .font(.subheadline).foregroundColor(Theme.text2)
                    }

                    ForEach(engine.wardrobe) { slot in
                        WardrobeRow(
                            slot: slot,
                            onToggle: { engine.setSlotWorn(id: slot.id, worn: !slot.isWorn) },
                            onStake: { engine.setSlotStake(id: slot.id, stake: $0) }
                        )
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("总筹码：\(engine.wornSlots.reduce(0) { $0 + $1.stake })")
                            .font(.headline).foregroundColor(Theme.accent2)
                        Text("输局按层序（外→内）褪下；赢局可赎回或加注。束缚仅跳绳折腿，不额外加身体束缚。")
                            .font(.caption).foregroundColor(Theme.text2)
                    }
                    .padding(14).cardBackground()
                }
                .padding(20)
            }
            .navigationTitle("衣着清单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { onDismiss() }.foregroundColor(Theme.accent)
                        .accessibilityLabel("完成衣着设置")
                }
            }
        }
    }
}

struct WardrobeRow: View {
    let slot: WardrobeSlot
    let onToggle: () -> Void
    let onStake: (Int) -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: slot.isWorn ? "checkmark.square.fill" : "square")
                    .font(.title2).foregroundColor(slot.isWorn ? Theme.accent : Theme.text2)
            }
            .frame(minWidth: 44, minHeight: 44)
            .accessibilityLabel(slot.isWorn ? "脱下\(slot.name)" : "穿上\(slot.name)")

            VStack(alignment: .leading, spacing: 2) {
                Text(slot.name).font(.subheadline.bold()).foregroundColor(Theme.text)
                Text("第 \(slot.layer + 1) 层").font(.caption2).foregroundColor(Theme.text2)
            }

            Spacer()

            Stepper(value: Binding(
                get: { slot.stake },
                set: { onStake($0) }
            ), in: 0...20) {
                Text("\(slot.stake) 注").font(.subheadline.monospacedDigit())
                    .foregroundColor(slot.isWorn ? Theme.accent2 : Theme.text2)
                    .frame(minWidth: 60)
            }
            .frame(minHeight: 44)
            .accessibilityLabel("\(slot.name)筹码值")
        }
        .padding(12)
        .background(slot.isWorn ? Theme.surface : Theme.surface.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
