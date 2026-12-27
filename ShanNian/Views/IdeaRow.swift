import SwiftUI

struct IdeaRow: View {
    let idea: Idea

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: idea.tag.symbol)
                        .font(.system(size: 10, weight: .semibold))
                    Text(idea.tag.title)
                        .font(.system(.caption2, design: .rounded, weight: .semibold))
                }
                .foregroundStyle(Theme.tagForeground(idea.tag))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Theme.tagBackground(idea.tag), in: Capsule())

                Text("·")
                    .foregroundStyle(Theme.secondaryInk.opacity(0.6))

                Text(idea.timeLabel)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(Theme.secondaryInk)

                Spacer(minLength: 8)

                if idea.isPinned {
                    Image(systemName: "star.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.accent)
                        .accessibilityLabel("已珍藏")
                }
            }

            Text(idea.text)
                .font(.system(.body, design: .rounded))
                .lineSpacing(5)
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
