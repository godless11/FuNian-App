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

    init(
        uuid: UUID = UUID(),
        text: String,
        tag: IdeaTag = .spark,
        createdAt: Date = Date(),
        isPinned: Bool = false
    ) {
        self.uuid = uuid
        self.text = text
        self.tagRaw = tag.rawValue
        self.createdAt = createdAt
        self.isPinned = isPinned
    }

    var tag: IdeaTag {
        get { IdeaTag(rawValue: tagRaw) ?? .spark }
        set { tagRaw = newValue.rawValue }
    }

    var timeLabel: String {
        let now = Date()
        let interval = max(0, now.timeIntervalSince(createdAt))
        if interval < 60 { return "刚刚" }

        let calendar = Calendar.current
        if calendar.isDateInToday(createdAt) {
            if interval < 3600 {
                return "\(max(1, Int(interval / 60))) 分钟前"
            }
            return Self.timeOnly.string(from: createdAt)
        }
        if calendar.isDateInYesterday(createdAt) {
            return "昨天 " + Self.timeOnly.string(from: createdAt)
        }
        let sameYear = calendar.component(.year, from: createdAt) == calendar.component(.year, from: now)
        return Self.dayFormatter(sameYear: sameYear).string(from: createdAt)
    }

    private static let timeOnly: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static func dayFormatter(sameYear: Bool) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = sameYear ? "M月d日" : "yyyy/M/d"
        return formatter
    }
}
