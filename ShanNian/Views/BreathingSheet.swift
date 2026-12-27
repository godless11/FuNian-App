import SwiftUI

private struct TapRipple: Identifiable {
    let id = UUID()
    let location: CGPoint
    var progress: CGFloat = 0
}

struct BreathingSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var inhaling = false
    @State private var ripples: [TapRipple] = []
    @State private var popCount = 0

    var body: some View {
        ZStack {
            Theme.canvas.ignoresSafeArea()

            Color.clear
                .contentShape(Rectangle())
                .onTapGesture(coordinateSpace: .local) { point in
                    spawnRipple(at: point)
                }

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.secondaryInk)
                            .frame(width: 44, height: 44)
                            .background(Theme.field, in: Circle())
                    }
                    .accessibilityLabel("关闭呼吸练习")
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer()

                Text("先不急着记录")
                    .font(.system(.title2, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.ink)

                Text("跟着光圈，慢慢把脑袋腾空")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(Theme.secondaryInk)
                    .padding(.top, 8)

                ZStack {
                    Circle()
                        .fill(Theme.tagGlow(.spark).opacity(0.2))
                        .frame(width: 280, height: 280)
                        .blur(radius: 32)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Theme.tagGlow(.spark).opacity(0.75),
                                    Theme.tagGlow(.drift).opacity(0.55),
                                    Theme.accent.opacity(0.12)
                                ],
                                center: .init(x: 0.38, y: 0.34),
                                startRadius: 12,
                                endRadius: 140
                            )
                        )
                        .frame(width: 228, height: 228)
                        .scaleEffect(orbScale)
                        .animation(
                            reduceMotion ? nil : .easeInOut(duration: inhaling ? 4 : 6),
                            value: inhaling
                        )

                    Text(reduceMotion ? "放松" : (inhaling ? "吸气" : "呼气"))
                        .font(.system(.title, design: .rounded, weight: .medium))
                        .foregroundStyle(Theme.ink)
                        .contentTransition(.opacity)
                }
                .frame(height: 320)
                .padding(.vertical, 20)

                Text(reduceMotion ? "按自己的节奏，自然呼吸" : (inhaling ? "慢慢吸进来 · 4 秒" : "轻轻吐出去 · 6 秒"))
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(Theme.secondaryInk)
                    .contentTransition(.numericText())

                Spacer()

                VStack(spacing: 14) {
                    Text(popCount > 0 ? "已吹散 \(popCount) 朵杂念 · 轻点屏幕继续" : "轻点屏幕任意处，吹散一朵杂念")
                        .font(.system(.footnote, design: .rounded))
                        .foregroundStyle(Theme.secondaryInk)

                    Button {
                        dismiss()
                    } label: {
                        Text("带着清爽回来")
                            .font(.system(.body, design: .rounded, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Theme.accent, in: Capsule())
                    }
                    .padding(.horizontal, 32)
                    .accessibilityIdentifier("finishBreathingButton")
                }
                .padding(.bottom, 32)
            }
            .allowsHitTesting(true)

            ForEach(ripples) { ripple in
                Circle()
                    .stroke(Theme.accent.opacity(0.55), lineWidth: 2)
                    .frame(width: 96, height: 96)
                    .scaleEffect(0.3 + ripple.progress * 1.4)
                    .opacity(Double(1 - ripple.progress))
                    .position(ripple.location)
                    .allowsHitTesting(false)
            }
        }
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                inhaling = true
                try? await Task.sleep(for: .seconds(4))
                if Task.isCancelled { break }
                inhaling = false
                try? await Task.sleep(for: .seconds(6))
            }
        }
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: popCount)
        .sensoryFeedback(.selection, trigger: inhaling)
        .presentationBackground(Theme.canvas)
    }

    private var orbScale: CGFloat {
        if reduceMotion { return 1 }
        return inhaling ? 1.12 : 0.84
    }

    private func spawnRipple(at point: CGPoint) {
        let ripple = TapRipple(location: point)
        let targetID = ripple.id
        ripples.append(ripple)
        popCount += 1
        withAnimation(.easeOut(duration: 0.85)) {
            if let index = ripples.firstIndex(where: { $0.id == targetID }) {
                ripples[index].progress = 1
            }
        }
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled else { return }
            ripples.removeAll { $0.id == targetID }
        }
    }
}
