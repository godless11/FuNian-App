import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

private enum StreamFilter: Equatable, Identifiable {
    case all
    case pinned
    case tag(IdeaTag)

    var id: String {
        switch self {
        case .all: return "all"
        case .pinned: return "pinned"
        case .tag(let tag): return tag.rawValue
        }
    }

    var title: String {
        switch self {
        case .all: return "全部"
        case .pinned: return "珍藏"
        case .tag(let tag): return tag.title
        }
    }

    var symbol: String? {
        switch self {
        case .all: return nil
        case .pinned: return "star"
        case .tag(let tag): return tag.symbol
        }
    }
}

private enum ActiveSheet: Identifiable {
    case breathe
    case editor(EditorTarget)

    var id: String {
        switch self {
        case .breathe: return "breathe"
        case .editor(let target): return target.id.uuidString
        }
    }
}

private struct IdeaSnapshot: Identifiable, Equatable {
    let token = UUID()
    let uuid: UUID
    let text: String
    let tag: IdeaTag
    let createdAt: Date
    let isPinned: Bool
    let stage: ActionStage
    let outcomeNote: String
    let outcomeUpdatedAt: Date?

    var id: UUID { token }

    init(idea: Idea) {
        uuid = idea.uuid
        text = idea.text
        tag = idea.tag
        createdAt = idea.createdAt
        isPinned = idea.isPinned
        stage = idea.stage
        outcomeNote = idea.outcomeNote
        outcomeUpdatedAt = idea.outcomeUpdatedAt
    }
}

private struct DayGroup: Identifiable {
    let day: Date
    let items: [Idea]
    var id: Date { day }
}

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var ideas: [Idea]

    @State private var draft = ""
    @State private var selectedTag: IdeaTag = .spark
    @State private var filter: StreamFilter = .all
    @State private var stageFilter: ActionStage?
    @State private var searchText = ""
    @State private var showSearch = false
    @State private var activeSheet: ActiveSheet?
    @State private var toastMessage: String?
    @State private var undoSnapshot: IdeaSnapshot?
    @State private var hapticTrigger = 0
    @FocusState private var composerFocused: Bool

    private let filters: [StreamFilter] = [.all, .pinned] + IdeaTag.allCases.map { .tag($0) }

    private var doneCount: Int {
        ideas.filter { $0.stage == .done }.count
    }

    private var dayGroups: [DayGroup] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = ideas.filter { idea in
            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .pinned: matchesFilter = idea.isPinned
            case .tag(let tag): matchesFilter = idea.tag == tag
            }
            guard matchesFilter else { return false }

            if let stageFilter, idea.stage != stageFilter {
                return false
            }

            guard !query.isEmpty else { return true }
            return idea.text.localizedCaseInsensitiveContains(query)
                || idea.outcomeNote.localizedCaseInsensitiveContains(query)
        }

        let grouped = Dictionary(grouping: filtered) { Idea.startOfDay($0.createdAt) }
        return grouped.map { (day, items) in
            let sorted = items.sorted { lhs, rhs in
                if lhs.isPinned != rhs.isPinned { return lhs.isPinned && !rhs.isPinned }
                return lhs.createdAt > rhs.createdAt
            }
            return DayGroup(day: day, items: sorted)
        }
        .sorted { $0.day > $1.day }
    }

    private var isFilteredView: Bool {
        filter != .all || stageFilter != nil || !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<11: return "早安，脑子里的光冒头了吗？"
        case 11..<14: return "午安，把一闪而过先接住。"
        case 14..<18: return "下午好，随手捡起点子。"
        default: return "晚上好，清空脑袋再休息。"
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                headerBar
                introBlock
                filterBar

                if showSearch {
                    searchField
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                if let stageFilter {
                    stageFilterBanner(stageFilter)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                streamContent
            }
            .background(Theme.canvas.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    if let snapshot = undoSnapshot {
                        undoBanner(snapshot)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    } else if let toastMessage {
                        Text(toastMessage)
                            .font(.system(.footnote, design: .rounded, weight: .medium))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Theme.card, in: Capsule())
                            .overlay { Capsule().strokeBorder(Theme.hairline, lineWidth: 1) }
                            .shadow(color: Color.black.opacity(0.05), radius: 8, y: 3)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }

                    ComposerBar(
                        text: $draft,
                        selectedTag: $selectedTag,
                        isFocused: $composerFocused,
                        onSave: saveDraft
                    )
                }
            }
            .sheet(item: $activeSheet) { destination in
                switch destination {
                case .breathe:
                    BreathingSheet()
                case .editor(let target):
                    IdeaEditorSheet(target: target) {
                        toastMessage = "修改已收好"
                    }
                }
            }
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.85), trigger: hapticTrigger)
            .sensoryFeedback(.selection, trigger: filter)
            .sensoryFeedback(.selection, trigger: selectedTag)
            .sensoryFeedback(.selection, trigger: stageFilter)
            .task(id: toastMessage) {
                guard toastMessage != nil else { return }
                try? await Task.sleep(for: .seconds(2.2))
                guard !Task.isCancelled else { return }
                toastMessage = nil
            }
            .task(id: undoSnapshot?.token) {
                guard undoSnapshot != nil else { return }
                try? await Task.sleep(for: .seconds(6))
                guard !Task.isCancelled else { return }
                undoSnapshot = nil
            }
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Theme.tagGlow(.spark).opacity(0.45))
                    .frame(width: 28, height: 28)
                Circle()
                    .fill(Theme.accent)
                    .frame(width: 16, height: 16)
                    .offset(x: 5, y: -4)
            }
            .frame(width: 30, height: 30)
            .accessibilityHidden(true)

            Text("浮念")
                .font(.system(.title2, design: .rounded, weight: .bold))
                .foregroundStyle(Theme.ink)

            Spacer()

            IdeaExportButton(ideas: ideas)

            Button {
                activeSheet = .breathe
            } label: {
                Label("透口气", systemImage: "wind")
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
                    .foregroundStyle(Theme.accentInk)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 40)
                    .background(Theme.accentSoft, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityHint("打开呼吸引导，吹散杂念")
            .accessibilityIdentifier("breatheButton")
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 14)
    }

    private var introBlock: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text(greeting)
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text("不用完整，一个词也算数。")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(Theme.secondaryInk)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 6) {
                Text("\(ideas.count) 颗")
                    .font(.system(.caption, design: .rounded, weight: .medium))
                    .foregroundStyle(Theme.secondaryInk)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.field, in: Capsule())

                if doneCount > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 10))
                        Text("已落地 \(doneCount)")
                            .font(.system(.caption2, design: .rounded, weight: .medium))
                    }
                    .foregroundStyle(Theme.tagForeground(.life))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.tagBackground(.life), in: Capsule())
                    .accessibilityLabel("已有 \(doneCount) 个灵感落地")
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
    }

    private var filterBar: some View {
        HStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(filters) { item in
                        filterChip(item)
                    }
                }
                .padding(.horizontal, 20)
            }

            Menu {
                Button {
                    stageFilter = nil
                } label: {
                    Text(stageFilter == nil ? "全部行动阶段 ✓" : "全部行动阶段")
                }
                Divider()
                ForEach(ActionStage.allCases) { stage in
                    Button {
                        stageFilter = stage
                    } label: {
                        Label(
                            stageFilter == stage ? "\(stage.title) ✓" : stage.title,
                            systemImage: stage.symbol
                        )
                    }
                }
            } label: {
                Image(systemName: stageFilter == nil ? "flag" : "flag.fill")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(stageFilter != nil ? Theme.accentInk : Theme.secondaryInk)
                    .frame(width: 44, height: 44)
                    .background(stageFilter != nil ? Theme.accentSoft : Theme.field, in: Circle())
            }
            .menuIndicator(.hidden)
            .accessibilityLabel("按行动阶段筛选")
            .accessibilityValue(stageFilter?.title ?? "全部阶段")

            Button {
                withAnimation(.easeOut(duration: 0.2)) {
                    showSearch.toggle()
                    if !showSearch { searchText = "" }
                }
            } label: {
                Image(systemName: showSearch ? "xmark" : "magnifyingglass")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(showSearch ? Theme.accentInk : Theme.secondaryInk)
                    .frame(width: 44, height: 44)
                    .background(showSearch ? Theme.accentSoft : Theme.field, in: Circle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 16)
            .accessibilityLabel(showSearch ? "关闭搜索" : "搜索点子")
        }
        .padding(.bottom, 6)
    }

    private func filterChip(_ item: StreamFilter) -> some View {
        let isSelected = filter == item
        return Button {
            filter = item
        } label: {
            HStack(spacing: 4) {
                if let symbol = item.symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 10, weight: .medium))
                }
                Text(item.title)
                    .font(.system(.subheadline, design: .rounded, weight: isSelected ? .semibold : .regular))
            }
            .foregroundStyle(isSelected ? Theme.ink : Theme.secondaryInk)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(isSelected ? Theme.card : Color.clear, in: Capsule())
            .overlay {
                Capsule().strokeBorder(isSelected ? Theme.hairline : Color.clear, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14))
                .foregroundStyle(Theme.secondaryInk)
            TextField("找找之前的点子或行动反馈", text: $searchText)
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(Theme.ink)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background(Theme.field, in: Capsule())
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private func stageFilterBanner(_ stage: ActionStage) -> some View {
        HStack(spacing: 8) {
            Image(systemName: stage.symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.stageForeground(stage))
            Text("只看「\(stage.title)」的点子")
                .font(.system(.footnote, design: .rounded, weight: .medium))
                .foregroundStyle(Theme.ink)
            Spacer()
            Button {
                stageFilter = nil
            } label: {
                Text("取消")
                    .font(.system(.footnote, design: .rounded, weight: .medium))
                    .foregroundStyle(Theme.accentInk)
                    .frame(minWidth: 44, minHeight: 32)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .background(Theme.card, in: Capsule())
        .overlay { Capsule().strokeBorder(Theme.hairline, lineWidth: 1) }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var streamContent: some View {
        if dayGroups.isEmpty {
            ScrollView {
                EmptyStreamView(isFiltered: isFilteredView || !ideas.isEmpty) { seed in
                    draft = seed
                    composerFocused = true
                }
                .padding(.top, 8)
            }
            .scrollDismissesKeyboard(.interactively)
        } else {
            List {
                ForEach(dayGroups) { group in
                    Section {
                        ForEach(group.items) { idea in
                            cardButton(for: idea)
                        }
                    } header: {
                        DayGroupHeader(date: group.day, count: group.items.count)
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .contentMargins(.top, 4, for: .scrollContent)
        }
    }

    private func cardButton(for idea: Idea) -> some View {
        Button {
            activeSheet = .editor(EditorTarget(idea: idea))
        } label: {
            IdeaRow(idea: idea)
        }
        .buttonStyle(CardPressStyle())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                togglePin(idea)
            } label: {
                Label(idea.isPinned ? "取消珍藏" : "珍藏", systemImage: idea.isPinned ? "star.slash" : "star.fill")
            }
            .tint(Theme.accent)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                deleteIdea(idea)
            } label: {
                Label("放下", systemImage: "trash")
            }
            Button {
                copyIdea(idea)
            } label: {
                Label("复制", systemImage: "doc.on.doc")
            }
            .tint(Color(hex: "6E93B8"))
        }
        .contextMenu {
            Menu("标记行动阶段") {
                ForEach(ActionStage.allCases) { stage in
                    Button {
                        quickSetStage(stage, for: idea)
                    } label: {
                        Label(stage.title, systemImage: stage.symbol)
                    }
                }
            }
            Button { togglePin(idea) } label: {
                Label(idea.isPinned ? "取消珍藏" : "珍藏", systemImage: idea.isPinned ? "star.slash" : "star")
            }
            Button { copyIdea(idea) } label: {
                Label("复制文字", systemImage: "doc.on.doc")
            }
            Button(role: .destructive) { deleteIdea(idea) } label: {
                Label("放下这个点子", systemImage: "trash")
            }
        }
    }

    private func undoBanner(_ snapshot: IdeaSnapshot) -> some View {
        HStack(spacing: 12) {
            Text("已轻轻放下这条点子")
                .font(.system(.footnote, design: .rounded))
                .foregroundStyle(Theme.ink)
            Spacer()
            Button {
                restore(snapshot)
            } label: {
                Text("撤销")
                    .font(.system(.footnote, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.accentInk)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 32)
                    .background(Theme.accentSoft, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Theme.card, in: Capsule())
        .overlay { Capsule().strokeBorder(Theme.hairline, lineWidth: 1) }
        .shadow(color: Color.black.opacity(0.05), radius: 8, y: 3)
        .padding(.horizontal, 16)
    }

    private func animated(_ body: () -> Void) {
        if reduceMotion {
            body()
        } else {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.86), body)
        }
    }

    private func saveDraft() {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let idea = Idea(text: trimmed, tag: selectedTag)
        modelContext.insert(idea)
        do {
            try modelContext.save()
            animated {
                draft = ""
                undoSnapshot = nil
                toastMessage = "已替你收好"
            }
            hapticTrigger += 1
        } catch {
            toastMessage = "保存没成功，再点一次试试"
        }
    }

    private func togglePin(_ idea: Idea) {
        idea.isPinned.toggle()
        do {
            try modelContext.save()
            hapticTrigger += 1
        } catch {
            toastMessage = "操作没保存上，请再试一次"
        }
    }

    private func quickSetStage(_ stage: ActionStage, for idea: Idea) {
        guard idea.stage != stage else { return }
        idea.stage = stage
        idea.outcomeUpdatedAt = (stage == .notStarted && idea.outcomeNote.isEmpty) ? nil : Date()
        do {
            try modelContext.save()
            toastMessage = "已标记为「\(stage.title)」"
            hapticTrigger += 1
        } catch {
            toastMessage = "标记没保存上，请再试一次"
        }
    }

    private func copyIdea(_ idea: Idea) {
        UIPasteboard.general.string = idea.text
        toastMessage = "已复制到剪贴板"
        hapticTrigger += 1
    }

    private func deleteIdea(_ idea: Idea) {
        let snapshot = IdeaSnapshot(idea: idea)
        animated {
            modelContext.delete(idea)
        }
        do {
            try modelContext.save()
            toastMessage = nil
            withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.86)) {
                undoSnapshot = snapshot
            }
            hapticTrigger += 1
        } catch {
            toastMessage = "删除没成功，请再试一次"
        }
    }

    private func restore(_ snapshot: IdeaSnapshot) {
        let restored = Idea(
            uuid: snapshot.uuid,
            text: snapshot.text,
            tag: snapshot.tag,
            createdAt: snapshot.createdAt,
            isPinned: snapshot.isPinned,
            stage: snapshot.stage,
            outcomeNote: snapshot.outcomeNote,
            outcomeUpdatedAt: snapshot.outcomeUpdatedAt
        )
        modelContext.insert(restored)
        do {
            try modelContext.save()
            withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.86)) {
                undoSnapshot = nil
            }
            toastMessage = "找回来了"
            hapticTrigger += 1
        } catch {
            toastMessage = "恢复失败，请再试一次"
        }
    }
}

private func makePreviewContainer(withSamples: Bool) -> ModelContainer {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Idea.self, configurations: configuration)
    if withSamples {
        let context = ModelContext(container)
        context.insert(Idea(
            text: "把阳台角落改成一个小小的读书角，只放一盏暖灯和一盆薄荷。",
            tag: .life,
            createdAt: Date().addingTimeInterval(-180)
        ))
        context.insert(Idea(
            text: "做一款打开就能发呆三分钟的小组件，不用打卡，也不用统计。",
            tag: .spark,
            createdAt: Date().addingTimeInterval(-1500),
            isPinned: true,
            stage: .inProgress,
            outcomeNote: "先在纸上画了两版草图，今晚准备把第一版界面搭出来。",
            outcomeUpdatedAt: Date().addingTimeInterval(-300)
        ))
        context.insert(Idea(
            text: "下周汇报试试用讲故事的方式开场，先讲那个卡住我们的瞬间。",
            tag: .work,
            createdAt: Date().addingTimeInterval(-90_000),
            stage: .done,
            outcomeNote: "试讲时用了那个开场，大家听得很专注，会后当场敲定了试点方向。",
            outcomeUpdatedAt: Date().addingTimeInterval(-3600)
        ))
        try? context.save()
    }
    return container
}

#Preview("按日分组与行动反馈") {
    ContentView()
        .modelContainer(makePreviewContainer(withSamples: true))
}

#Preview("空状态 · 深色") {
    ContentView()
        .preferredColorScheme(.dark)
        .modelContainer(makePreviewContainer(withSamples: false))
}

// Local export only. No changes to the SwiftData model or its identifiers.
private struct IdeaExportRow: Encodable {
    let uuid: UUID
    let text: String
    let tagRaw: String
    let createdAt: Date
    let isPinned: Bool
    let stageRaw: String
    let outcomeNote: String
    let outcomeUpdatedAt: Date?
}

private struct IdeaJSONDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        data = bytes
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

private struct IdeaExportButton: View {
    let ideas: [Idea]
    @State private var document: IdeaJSONDocument?
    @State private var saving = false
    @State private var errorMessage: String?
    @State private var showError = false

    var body: some View {
        Button(action: prepareExport) {
            Image(systemName: "square.and.arrow.up")
                .foregroundStyle(Theme.accentInk)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(ideas.isEmpty || saving)
        .opacity(ideas.isEmpty ? 0.4 : 1)
        .accessibilityLabel("导出全部 \(ideas.count) 条浮念为 JSON")
        .accessibilityIdentifier("exportIdeasButton")
        .fileExporter(isPresented: $saving, document: document,
                      contentType: .json, defaultFilename: "funian") { result in
            if case .failure(let error) = result,
               (error as? CocoaError)?.code != .userCancelled {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
        .onChange(of: saving) { _, active in
            if !active { document = nil }
        }
        .alert("无法导出浮念", isPresented: $showError) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func prepareExport() {
        guard !ideas.isEmpty else { return }
        do {
            let rows = ideas.map {
                IdeaExportRow(uuid: $0.uuid, text: $0.text, tagRaw: $0.tagRaw,
                              createdAt: $0.createdAt, isPinned: $0.isPinned,
                              stageRaw: $0.stageRaw, outcomeNote: $0.outcomeNote,
                              outcomeUpdatedAt: $0.outcomeUpdatedAt)
            }.sorted { $0.uuid.uuidString < $1.uuid.uuidString }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            encoder.dateEncodingStrategy = .custom { date, encoder in
                var value = encoder.singleValueContainer()
                try value.encode(date.ISO8601Format(Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
            }
            document = IdeaJSONDocument(data: try encoder.encode(rows))
            saving = true
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
