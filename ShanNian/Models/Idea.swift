import Foundation
import SwiftData

enum IdeaTag: String, CaseIterable, Identifiable {
    case spark
    case life
    case work
    case drift

    var id: String { rawValue }

    var title: String {
        switch self {
        case .spark: return "灵感"
        case .life: return "日常"
        case .work: return "工作"
        case .drift: return "放空"
        }
    }

    var symbol: String {
        switch self {
        case .spark: return "sparkle"
        case .life: return "leaf"
        case .work: return "briefcase"
        case .drift: return "cloud"
        }
    }

    static let seeds: [String] = [
        "如果周末多出半天完全自由的时间，我想…",
        "给日常生活加一个 5% 的小改变",
        "最近有什么小东西，让眼睛突然一亮？"
    ]
}

@Model
final class Idea {
    var uuid: UUID
    var text: String
    var tagRaw: String
    var createdAt: Date
    var isPinned: Bool
    var stageRaw: String = ActionStage.notStarted.rawValue
    var outcomeNote: String = ""
    var outcomeUpdatedAt: Date? = nil

    init(
        uuid: UUID = UUID(),
        text: String,
        tag: IdeaTag = .spark,
        createdAt: Date = Date(),
        isPinned: Bool = false,
        stage: ActionStage = .notStarted,
        outcomeNote: String = "",
        outcomeUpdatedAt: Date? = nil
    ) {
        self.uuid = uuid
        self.text = text
        self.tagRaw = tag.rawValue
        self.createdAt = createdAt
        self.isPinned = isPinned
        self.stageRaw = stage.rawValue
        self.outcomeNote = outcomeNote
        self.outcomeUpdatedAt = outcomeUpdatedAt
    }

    var tag: IdeaTag {
        get { IdeaTag(rawValue: tagRaw) ?? .spark }
        set { tagRaw = newValue.rawValue }
    }

    var stage: ActionStage {
        get { ActionStage(rawValue: stageRaw) ?? .notStarted }
        set { stageRaw = newValue.rawValue }
    }

    var cardDateTimeLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(createdAt) {
            return "今天 " + Self.hourMinute.string(from: createdAt)
        }
        if calendar.isDateInYesterday(createdAt) {
            return "昨天 " + Self.hourMinute.string(from: createdAt)
        }
        let sameYear = calendar.component(.year, from: createdAt) == calendar.component(.year, from: Date())
        return Self.dateTimeFormatter(sameYear: sameYear).string(from: createdAt)
    }

    var fullCreatedLabel: String {
        Self.fullFormatter.string(from: createdAt)
    }

    static func startOfDay(_ date: Date) -> Date {
        Calendar.current.startOfDay(for: date)
    }

    static func dayMainTitle(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "今天" }
        if calendar.isDateInYesterday(date) { return "昨天" }
        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: Date())
        return Self.dayTitleFormatter(sameYear: sameYear).string(from: date)
    }

    static func dayWeekdayLabel(for date: Date) -> String {
        let calendar = Calendar.current
        let weekday = Self.weekday.string(from: date)
        if calendar.isDateInToday(date) || calendar.isDateInYesterday(date) {
            return Self.shortMonthDay.string(from: date) + " · " + weekday
        }
        return weekday
    }

    static func shortDateTime(_ date: Date) -> String {
        Self.shortDateTimeFormatter.string(from: date)
    }

    private static let hourMinute: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let shortMonthDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter
    }()

    private static let weekday: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "EEEE"
        return formatter
    }()

    private static let shortDateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M/d HH:mm"
        return formatter
    }()

    private static let fullFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日 HH:mm"
        return formatter
    }()

    private static func dateTimeFormatter(sameYear: Bool) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = sameYear ? "M月d日 HH:mm" : "yyyy/M/d HH:mm"
        return formatter
    }

    private static func dayTitleFormatter(sameYear: Bool) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = sameYear ? "M月d日" : "yyyy年M月d日"
        return formatter
    }
}
