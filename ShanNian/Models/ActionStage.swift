import Foundation

enum ActionStage: String, CaseIterable, Identifiable, Codable {
    case notStarted
    case inProgress
    case done
    case shelved

    var id: String { rawValue }

    var title: String {
        switch self {
        case .notStarted: return "待行动"
        case .inProgress: return "行动中"
        case .done: return "已落地"
        case .shelved: return "暂缓"
        }
    }

    var symbol: String {
        switch self {
        case .notStarted: return "circle"
        case .inProgress: return "figure.walk"
        case .done: return "checkmark.seal"
        case .shelved: return "pause.circle"
        }
    }

    var feedbackPlaceholder: String {
        switch self {
        case .notStarted: return "想到什么后续就写一句：比如打算先做什么准备、需要先问谁…"
        case .inProgress: return "最近为它做了哪一步？卡在哪里也可以写下来，不着急…"
        case .done: return "做成了什么？效果怎么样？比如：终于在阳台种下了薄荷，风一吹真好闻。"
        case .shelved: return "为什么先放一放？也可以记下来，等以后缘分到了再捡起来。"
        }
    }
}
