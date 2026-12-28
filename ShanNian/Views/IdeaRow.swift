import SwiftUI

struct IdeaRow: View {
    let idea: Idea

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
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

                Text(idea.cardDateTimeLabel)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(Theme.secondaryInk)

                Spacer(minLength: 4)

                if idea.stage != .notStarted {
                    HStack(spacing: 3) {
                        Image(systemName: idea.stage.symbol)
                            .font(.system(size: 10, weight: .semibold))
                        Text(idea.stage.title)
                            .font(.system(.caption2, design: .rounded, weight: .semibold))
                    }
                    .foregroundStyle(Theme.stageForeground(idea.stage))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.stageBackground(idea.stage), in: Capsule())
                }

                if idea.isPinned {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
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

            if !idea.outcomeNote.isEmpty {
                feedbackBlock
            }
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

    private var feedbackTitleColor: Color {
        idea.stage == .notStarted ? Theme.accentInk : Theme.stageForeground(idea.stage)
    }

    private var feedbackTitle: String {
        idea.stage == .notStarted ? "行动记录" : "\(idea.stage.title) · 反馈"
    }

    private var feedbackBlock: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Image(systemName: "arrow.turn.down.right")
                    .font(.system(size: 10, weight: .semibold))
                Text(feedbackTitle)
                    .font(.system(.caption2, design: .rounded, weight: .semibold))
                Spacer(minLength: 6)
                if let updatedAt = idea.outcomeUpdatedAt {
                    Text("更新于 " + Idea.shortDateTime(updatedAt))
                        .font(.system(size: 10, design: .rounded))
                        .foregroundStyle(Theme.secondaryInk)
                }
            }
            .foregroundStyle(feedbackTitleColor)

            Text(idea.outcomeNote)
                .font(.system(.subheadline, design: .rounded))
                .lineSpacing(4)
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
