import SwiftUI
import SwiftData

struct EditorTarget: Identifiable {
    let id = UUID()
    let idea: Idea
}

private struct FeedbackSuggestion: Identifiable {
    let id = UUID()
    let text: String
    let stage: ActionStage
}

struct IdeaEditorSheet: View {
    private enum Field {
        case mainText
        case outcome
    }

    private let suggestions = [
        FeedbackSuggestion(text: "先迈出最小的一步试试看", stage: .inProgress),
        FeedbackSuggestion(text: "做出来了，效果比预想的还舒服", stage: .done),
        FeedbackSuggestion(text: "最近太忙，先放在心里缓一缓", stage: .shelved)
    ]

    let target: EditorTarget
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var draftText: String
    @State private var draftTag: IdeaTag
    @State private var draftPinned: Bool
    @State private var draftStage: ActionStage
    @State private var draftOutcome: String
    @State private var saveError: String?
    @FocusState private var focusedField: Field?

    init(target: EditorTarget, onSaved: @escaping () -> Void = {}) {
        self.target = target
        self.onSaved = onSaved
        _draftText = State(initialValue: target.idea.text)
        _draftTag = State(initialValue: target.idea.tag)
        _draftPinned = State(initialValue: target.idea.isPinned)
        _draftStage = State(initialValue: target.idea.stage)
        _draftOutcome = State(initialValue: target.idea.outcomeNote)
    }

    private var trimmedText: String {
        draftText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    tagPicker
                    mainTextCard
                    feedbackCard
                    footerMeta

                    if let saveError {
                        Text(saveError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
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
                    Button("完成") { focusedField = nil }
                }
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: draftPinned)
            .sensoryFeedback(.selection, trigger: draftStage)
        }
        .presentationDetents([.large])
    }

    private var tagPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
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
            }
        }
    }

    private var mainTextCard: some View {
        TextEditor(text: $draftText)
            .font(.system(.body, design: .rounded))
            .lineSpacing(6)
            .foregroundStyle(Theme.ink)
            .scrollContentBackground(.hidden)
            .focused($focusedField, equals: .mainText)
            .padding(14)
            .frame(height: 130)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Theme.hairline, lineWidth: 1)
            }
    }

    private var feedbackCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "flag")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.accentInk)
                Text("行动与结果反馈")
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                if let updatedAt = target.idea.outcomeUpdatedAt {
                    Text("上次更新 " + Idea.shortDateTime(updatedAt))
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(Theme.secondaryInk)
                }
            }

            Text("后来为它做了什么？结果怎么样？想起来了就回来补一笔，不用给自己设期限。")
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(Theme.secondaryInk)
                .lineSpacing(3)

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)],
                spacing: 8
            ) {
                ForEach(ActionStage.allCases) { stage in
                    stageButton(stage)
                }
            }

            ZStack(alignment: .topLeading) {
                if draftOutcome.isEmpty {
                    Text(draftStage.feedbackPlaceholder)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(Theme.secondaryInk.opacity(0.75))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $draftOutcome)
                    .font(.system(.subheadline, design: .rounded))
                    .lineSpacing(4)
                    .foregroundStyle(Theme.ink)
                    .scrollContentBackground(.hidden)
                    .focused($focusedField, equals: .outcome)
                    .frame(minHeight: 96, maxHeight: 150)
                    .padding(8)
            }
            .background(Theme.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityLabel("行动反馈内容")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(suggestions) { item in
                        Button {
                            applySuggestion(item)
                        } label: {
                            Text(item.text)
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(Theme.stageForeground(item.stage))
                                .padding(.horizontal, 11)
                                .frame(minHeight: 34)
                                .background(Theme.stageBackground(item.stage), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("填入这条参考描述并更新行动阶段，可继续修改")
                    }
                }
            }
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 1)
        }
    }

    private func stageButton(_ stage: ActionStage) -> some View {
        let selected = draftStage == stage
        return Button {
            draftStage = stage
        } label: {
            HStack(spacing: 5) {
                Image(systemName: stage.symbol)
                    .font(.system(size: 13, weight: .medium))
                Text(stage.title)
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
            }
            .foregroundStyle(selected ? Theme.stageForeground(stage) : Theme.secondaryInk)
            .frame(maxWidth: .infinity, minHeight: 42)
            .background(selected ? Theme.stageBackground(stage) : Theme.field, in: Capsule())
            .overlay {
                Capsule().strokeBorder(
                    selected ? Theme.stageForeground(stage).opacity(0.35) : Color.clear,
                    lineWidth: 1
                )
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("行动阶段 \(stage.title)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var footerMeta: some View {
        HStack {
            Text("创建于 " + target.idea.fullCreatedLabel)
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
        .padding(.horizontal, 4)
    }

    private func applySuggestion(_ item: FeedbackSuggestion) {
        draftStage = item.stage
        let clean = draftOutcome.trimmingCharacters(in: .whitespacesAndNewlines)
        draftOutcome = clean.isEmpty ? item.text : clean + "\n" + item.text
        focusedField = .outcome
    }

    private func save() {
        guard !trimmedText.isEmpty else { return }
        let idea = target.idea
        let cleanOutcome = draftOutcome.trimmingCharacters(in: .whitespacesAndNewlines)

        idea.text = trimmedText
        idea.tag = draftTag
        idea.isPinned = draftPinned

        if idea.stage != draftStage || idea.outcomeNote != cleanOutcome {
            idea.outcomeUpdatedAt = (draftStage == .notStarted && cleanOutcome.isEmpty) ? nil : Date()
        }
        idea.stage = draftStage
        idea.outcomeNote = cleanOutcome

        do {
            try modelContext.save()
            onSaved()
            dismiss()
        } catch {
            saveError = "保存失败，请再试一次。"
        }
    }
}
