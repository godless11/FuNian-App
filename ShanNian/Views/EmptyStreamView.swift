import SwiftUI

struct EmptyStreamView: View {
    var isFiltered: Bool = false
    var onPickSeed: ((String) -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Theme.tagGlow(.spark).opacity(0.16))
                    .frame(width: 128, height: 128)
                    .blur(radius: 12)
                    .offset(x: floating ? -6 : 6, y: floating ? -4 : 4)

                Circle()
                    .fill(Theme.tagGlow(.drift).opacity(0.2))
                    .frame(width: 72, height: 72)
                    .offset(x: 26, y: -16)
                    .scaleEffect(floating ? 1.06 : 0.96)

                Circle()
                    .fill(Theme.card)
                    .frame(width: 68, height: 68)
                    .overlay {
                        Circle().strokeBorder(Theme.hairline, lineWidth: 1)
                    }
                    .overlay {
                        Image(systemName: "sparkle")
                            .font(.system(size: 24, weight: .light))
                            .foregroundStyle(Theme.accent)
                    }
                    .offset(x: -12, y: 14)
            }
            .frame(height: 132)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 4.5).repeatForever(autoreverses: true)) {
                    floating = true
                }
            }

            VStack(spacing: 8) {
                Text(isFiltered ? "这一类还没有闪念" : "脑袋空空，也很舒服")
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(isFiltered ? "换个分类看看，或者现在记下一条。" : "不用憋大招，一个词、一句话都值得被接住。")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(Theme.secondaryInk)
                    .multilineTextAlignment(.center)
            }

            if !isFiltered, let onPickSeed {
                VStack(spacing: 10) {
                    Text("不知道写什么？从一颗小种子开始")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(Theme.secondaryInk)
                        .padding(.top, 4)

                    ForEach(IdeaTag.seeds, id: \.self) { seed in
                        Button {
                            onPickSeed(seed)
                        } label: {
                            Text(seed)
                                .font(.system(.footnote, design: .rounded))
                                .foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.leading)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(Theme.hairline, lineWidth: 1)
                                }
                        }
                        .buttonStyle(CardPressStyle())
                    }
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 28)
        .padding(.top, 24)
        .padding(.bottom, 40)
    }
}
