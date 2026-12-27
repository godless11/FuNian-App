import SwiftData
import SwiftUI
import UIKit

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

    var id: UUID { token }

    init(idea: Idea) {
        uuid = idea.uuid
        text = idea.text
        tag = idea.tag
        createdAt = idea.createdAt
        isPinned = idea.isPinned
    }
}

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var ideas: [Idea]

    @State private var draft = ""
    @State private var selectedTag: IdeaTag = .spark
    @State private var filter: StreamFilter = .all
    @State private var searchText = ""
    @State private var showSearch = false
    @State private var activeSheet: ActiveSheet?
    @State private var toastMessage: String?
    @State private var undoSnapshot: IdeaSnapshot?
    @State private var hapticTrigger = 0
    @FocusState private var composerFocused: Bool

    private let filters: [StreamFilter] = [.all, .pinned] + IdeaTag.allCases.map { .tag($0) }

    private var sortedIdeas: [Idea] {
        ideas.sorted { lhs, rhs in
            if lhs.isPinned != rhs.isPinned { return lhs.isPinned && !rhs.isPinned }
            return lhs.createdAt > rhs.createdAt
        }
    }

    private var visibleIdeas: [Idea] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return sortedIdeas.filter { idea in
            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .pinned: matchesFilter = idea.isPinned
            case .tag(let tag): matchesFilter = idea.tag == tag
            }
            guard matchesFilter else { return false }
            return query.isEmpty || idea.text.localizedCaseInsensitiveContains(query)
        }
    }

    private var isFilteredView: Bool {
        filter != .all || !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 5) {
                Text(greeting)
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text("不用完整，一个词也算数。")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(Theme.secondaryInk)
            }
            Spacer(minLength: 8)
            Text("\(ideas.count) 颗")
                .font(.system(.caption, design: .rounded, weight: .medium))
                .foregroundStyle(Theme.secondaryInk)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Theme.field, in: Capsule())
                .accessibilityLabel("共收集 \(ideas.count) 个点子")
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
            TextField("找找之前的点子", text: $searchText)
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

    @ViewBuilder
    private var streamContent: some View {
        if visibleIdeas.isEmpty {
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
                ForEach(visibleIdeas) { idea in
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
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .contentMargins(.top, 4, for: .scrollContent)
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
            isPinned: snapshot.isPinned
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
        context.insert(Idea(text: "把阳台角落改成一个小小的读书角，只放一盏暖灯和一盆薄荷。", tag: .life, createdAt: Date().addingTimeInterval(-180)))
        context.insert(Idea(text: "做一款打开就能发呆三分钟的小组件，不用打卡，也不用统计。", tag: .spark, createdAt: Date().addingTimeInterval(-1500), isPinned: true))
        context.insert(Idea(text: "下周汇报试试用讲故事的方式开场，先讲那个卡住我们的瞬间。", tag: .work, createdAt: Date().addingTimeInterval(-7200)))
        try? context.save()
    }
    return container
}

#Preview("闪念溪流") {
    ContentView()
        .modelContainer(makePreviewContainer(withSamples: true))
}

#Preview("空状态 · 深色") {
    ContentView()
        .preferredColorScheme(.dark)
        .modelContainer(makePreviewContainer(withSamples: false))
}
