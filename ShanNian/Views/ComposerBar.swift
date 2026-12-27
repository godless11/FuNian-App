import SwiftUI

struct ComposerBar: View {
    @Binding var text: String
    @Binding var selectedTag: IdeaTag
    @FocusState.Binding var isFocused: Bool
    let onSave: () -> Void

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                ForEach(IdeaTag.allCases) { tag in
                    tagChip(tag)
                }
                Spacer(minLength: 0)
            }

            HStack(alignment: .bottom, spacing: 10) {
                TextField("此刻在想什么？随手丢进来…", text: $text, axis: .vertical)
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1...5)
                    .focused($isFocused)
                    .submitLabel(.send)
                    .onSubmit(onSave)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .frame(minHeight: 44, alignment: .center)
                    .background(Theme.field, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .accessibilityIdentifier("ideaInput")
                    .accessibilityLabel("点子内容")

                Button(action: onSave) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(
                            trimmedText.isEmpty ? Theme.secondaryInk.opacity(0.3) : Theme.accent,
                            in: Circle()
                        )
                }
                .disabled(trimmedText.isEmpty)
                .accessibilityLabel("收好点子")
                .accessibilityHint("保存这条点子到列表")
                .accessibilityIdentifier("saveIdeaButton")
            }
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.05), radius: 18, x: 0, y: 6)
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 6)
        .background(Theme.canvas.opacity(0.92))
    }

    private func tagChip(_ tag: IdeaTag) -> some View {
        let isSelected = selectedTag == tag
        return Button {
            selectedTag = tag
        } label: {
            HStack(spacing: 4) {
                Image(systemName: tag.symbol)
                    .font(.system(size: 11, weight: .medium))
                Text(tag.title)
                    .font(.system(.caption, design: .rounded, weight: .medium))
            }
            .foregroundStyle(isSelected ? Theme.tagForeground(tag) : Theme.secondaryInk)
            .padding(.horizontal, 11)
            .frame(minHeight: 36)
            .background(
                isSelected ? Theme.tagBackground(tag) : Theme.field,
                in: Capsule()
            )
            .overlay {
                Capsule().strokeBorder(
                    isSelected ? Theme.tagForeground(tag).opacity(0.3) : Color.clear,
                    lineWidth: 1
                )
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("分类 \(tag.title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
