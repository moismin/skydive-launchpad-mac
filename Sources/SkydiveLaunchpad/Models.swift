import Foundation

enum RiskLevel: String, Codable, CaseIterable, Identifiable {
    case low, medium, high
    var id: String { rawValue }
    var title: String {
        switch self { case .low: return "低风险"; case .medium: return "中风险"; case .high: return "高风险" }
    }
}

enum ExecutionMode: String, Codable, CaseIterable, Identifiable {
    case direct, reviewFirst
    var id: String { rawValue }
    var title: String { self == .direct ? "直接执行" : "先检查再执行" }
}

enum HandoffStage: Equatable {
    case review, execute
}

struct CommandParameter: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var key: String
    var label: String
    var defaultValue: String = ""

    var normalizedKey: String {
        key.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct QuickCommand: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var title: String
    var summary: String
    var category: String
    /// A URL, file path, or app path to put on screen before handing off to Skydive.
    var target: String
    /// Use {{key}} placeholders that match the parameters below.
    var promptTemplate: String
    var completionCriteria: String = ""
    var riskLevel: RiskLevel = .low
    var executionMode: ExecutionMode = .direct
    var parameters: [CommandParameter] = []
    var isFavorite: Bool = false
    var launchCount: Int = 0
    var lastUsedAt: Date?

    var requiresReview: Bool { riskLevel == .high || executionMode == .reviewFirst }

    private enum CodingKeys: String, CodingKey {
        case id, title, summary, category, target, promptTemplate, completionCriteria
        case riskLevel, executionMode, parameters, isFavorite, launchCount, lastUsedAt
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try values.decodeIfPresent(String.self, forKey: .title) ?? "未命名指令"
        summary = try values.decodeIfPresent(String.self, forKey: .summary) ?? ""
        category = try values.decodeIfPresent(String.self, forKey: .category) ?? "常用"
        target = try values.decodeIfPresent(String.self, forKey: .target) ?? ""
        promptTemplate = try values.decodeIfPresent(String.self, forKey: .promptTemplate) ?? ""
        completionCriteria = try values.decodeIfPresent(String.self, forKey: .completionCriteria) ?? ""
        riskLevel = try values.decodeIfPresent(RiskLevel.self, forKey: .riskLevel) ?? .low
        executionMode = try values.decodeIfPresent(ExecutionMode.self, forKey: .executionMode) ?? .direct
        parameters = try values.decodeIfPresent([CommandParameter].self, forKey: .parameters) ?? []
        isFavorite = try values.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
        launchCount = try values.decodeIfPresent(Int.self, forKey: .launchCount) ?? 0
        lastUsedAt = try values.decodeIfPresent(Date.self, forKey: .lastUsedAt)
    }

    init(
        id: UUID = UUID(), title: String, summary: String, category: String,
        target: String, promptTemplate: String, completionCriteria: String = "",
        riskLevel: RiskLevel = .low, executionMode: ExecutionMode = .direct,
        parameters: [CommandParameter] = [], isFavorite: Bool = false,
        launchCount: Int = 0, lastUsedAt: Date? = nil
    ) {
        self.id = id; self.title = title; self.summary = summary; self.category = category
        self.target = target; self.promptTemplate = promptTemplate
        self.completionCriteria = completionCriteria; self.riskLevel = riskLevel
        self.executionMode = executionMode; self.parameters = parameters
        self.isFavorite = isFavorite; self.launchCount = launchCount; self.lastUsedAt = lastUsedAt
    }

    func renderPrompt(values: [UUID: String]) -> String {
        var result = promptTemplate
        for parameter in parameters {
            let value = values[parameter.id] ?? parameter.defaultValue
            result = result.replacingOccurrences(
                of: "{{\(parameter.normalizedKey)}}",
                with: value
            )
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func blank() -> QuickCommand {
        QuickCommand(
            title: "新建常用指令",
            summary: "",
            category: "常用",
            target: "",
            promptTemplate: ""
        )
    }

    static func examples() -> [QuickCommand] {
        [
            QuickCommand(
                title: "更新页面中的一条记录",
                summary: "打开目标页面后，按关键词修改指定字段。",
                category: "网页工作",
                target: "",
                promptTemplate: "在当前页面找到标题包含「{{keyword}}」的记录，将「{{field}}」改为「{{value}}」。完成后确认页面显示的新内容，并告诉我结果。",
                completionCriteria: "目标记录的指定字段显示为新内容，并向我报告结果。",
                parameters: [
                    CommandParameter(key: "keyword", label: "记录关键词"),
                    CommandParameter(key: "field", label: "字段名称"),
                    CommandParameter(key: "value", label: "新内容")
                ],
                isFavorite: true
            ),
            QuickCommand(
                title: "搜索文件并汇总位置",
                summary: "在已打开的文件夹中查找文件，只汇报结果。",
                category: "文件管理",
                target: "",
                promptTemplate: "在当前文件夹中搜索名称包含「{{keyword}}」的文件，列出匹配文件的名称和位置。不要移动或删除文件。",
                completionCriteria: "列出匹配文件的名称和路径，不更改文件。",
                parameters: [
                    CommandParameter(key: "keyword", label: "文件名关键词")
                ],
                isFavorite: false
            ),
            QuickCommand(
                title: "整理当前页面内容",
                summary: "把当前可见内容整理成简短、可读的要点。",
                category: "文字处理",
                target: "",
                promptTemplate: "把当前页面中关于「{{topic}}」的内容整理成不超过 {{count}} 条要点，保留关键事实和原有语气，直接给我整理结果。",
                completionCriteria: "要点不超过指定数量，且未丢失关键事实。",
                parameters: [
                    CommandParameter(key: "topic", label: "整理主题"),
                    CommandParameter(key: "count", label: "最多几条", defaultValue: "5")
                ],
                isFavorite: false
            ),
            QuickCommand(
                title: "先检查再发布修改",
                summary: "让 Skydive 先检查目标和计划，确认后再复制执行指令。",
                category: "审核与发布",
                target: "",
                promptTemplate: "在当前页面找到「{{item}}」，将内容修改为「{{change}}」。",
                completionCriteria: "目标内容更新后，确认页面显示正确；发布前说明将影响的对象。",
                riskLevel: .high,
                executionMode: .reviewFirst,
                parameters: [
                    CommandParameter(key: "item", label: "目标条目"),
                    CommandParameter(key: "change", label: "修改内容")
                ]
            )
        ]
    }
}

struct TemplateBundle: Codable {
    var schemaVersion: Int = 1
    var commands: [QuickCommandTemplate]
}

struct QuickCommandTemplate: Codable {
    var id: UUID
    var title: String
    var summary: String
    var category: String
    var target: String
    var promptTemplate: String
    var completionCriteria: String
    var riskLevel: RiskLevel
    var executionMode: ExecutionMode
    var parameters: [CommandParameter]
    var isFavorite: Bool

    init(_ command: QuickCommand) {
        id = command.id; title = command.title; summary = command.summary
        category = command.category; target = command.target
        promptTemplate = command.promptTemplate; completionCriteria = command.completionCriteria
        riskLevel = command.riskLevel; executionMode = command.executionMode
        parameters = command.parameters; isFavorite = command.isFavorite
    }

    func makeCommand(keeping usage: QuickCommand? = nil) -> QuickCommand {
        QuickCommand(
            id: id, title: title, summary: summary, category: category, target: target,
            promptTemplate: promptTemplate, completionCriteria: completionCriteria,
            riskLevel: riskLevel, executionMode: executionMode, parameters: parameters,
            isFavorite: isFavorite, launchCount: usage?.launchCount ?? 0,
            lastUsedAt: usage?.lastUsedAt
        )
    }
}

struct TaskRunRecord: Codable, Identifiable {
    var id: UUID = UUID()
    var commandID: UUID
    var commandTitle: String
    var startedAt: Date
    var elapsedSeconds: Int
    var reworkCount: Int
    var completed: Bool
}

struct ActiveTaskSession {
    var command: QuickCommand
    var accumulatedSeconds: Int = 0
    var runningSince: Date?
    var firstStartedAt: Date?
    var reworkCount: Int = 0

    func elapsed(at now: Date = Date()) -> Int {
        accumulatedSeconds + (runningSince.map { max(0, Int(now.timeIntervalSince($0))) } ?? 0)
    }
}
