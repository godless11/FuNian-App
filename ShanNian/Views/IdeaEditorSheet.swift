import SwiftUI
import SwiftData

struct EditorTarget: Identifiable {
    let id = UUID()
    let idea: Idea
}

struct IdeaEditorSheet: View {
    let target: EditorTarget
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var draftText: String
    @State private var draftTag: IdeaTag
    @State private var draftPinned: Bool
    @State private var saveError: String?
    @FocusState private var editorFocused: Bool

    init(target: EditorTarget, onSaved: @escaping () -> Void = {}) {
        self.target = target
        self.onSaved = onSaved
        _draftText = State(initialValue: target.idea.text)
        _draftTag = State(initialValue: target.idea.tag)
        _draftPinned = State(initialValue: target.idea.isPinned)
    }

    private var trimmedText: String {
        draftText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 8) {
                    ForEach(IdeaTag.allCases) { tag in
                        let selected = draftTag == tag
                        Button {
                            draftTag = tag
                        } label: {
                            Label(tag.title, systemImage: tag.symbol)
                                .font(.system(.subheadline, design: .rounded, weight: .medium))
                                .foregroundStyle(selected ? Theme.tagForeground(tag) : Theme.secondaryInk)
                                .padding(.horizontal, 13)
                                .frame(minHeight: 40)
                                .background(
                                    selected ? Theme.tagBackground(tag) : Theme.field,
                                    in: Capsule()
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                    Spacer(minLength: 0)
                }

                TextEditor(text: $draftText)
                    .font(.system(.body, design: .rounded))
                    .lineSpacing(6)
                    .foregroundStyle(Theme.ink)
                    .scrollContentBackground(.hidden)
                    .focused($editorFocused)
                    .padding(14)
                    .frame(maxHeight: .infinity)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(Theme.hairline, lineWidth: 1)
                    }

                HStack {
                    Text("创建于 \(target.idea.timeLabel)")
                        .font(.system(.footnote, design: .rounded))
                        .foregroundStyle(Theme.secondaryInk)
                    Spacer()
                    Button {
                        draftPinned.toggle()
                    } label: {
                        Label(draftPinned ? "已珍藏" : "珍藏", systemImage: draftPinned ? "star.fill" : "star")
                            .font(.system(.subheadline, design: .rounded, weight: .medium))
                            .foregroundStyle(draftPinned ? Theme.accent : Theme.secondaryInk)
                            .frame(minWidth: 64, minHeight: 40)
                            .background(Theme.accentSoft.opacity(draftPinned ? 1 : 0.45), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                if let saveError {
                    Text(saveError)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding(20)
            .background(Theme.canvas.ignoresSafeArea())
            .navigationTitle("整理这个点子")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("收好", action: save)
                        .fontWeight(.semibold)
                        .disabled(trimmedText.isEmpty)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") { editorFocused = false }
                }
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: draftPinned)
        }
        .presentationDetents([.large])
    }

    private func save() {
        guard !trimmedText.isEmpty else { return }
        let idea = target.idea
        idea.text = trimmedText
        idea.tag = draftTag
        idea.isPinned = draftPinned
        do {
            try modelContext.save()
            onSaved()
            dismiss()
        } catch {
            saveError = "保存失败，请再试一次。"
        }
    }
}
