import Foundation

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
    var parameters: [CommandParameter] = []
    var isFavorite: Bool = false
    var launchCount: Int = 0
    var lastUsedAt: Date?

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
                parameters: [
                    CommandParameter(key: "topic", label: "整理主题"),
                    CommandParameter(key: "count", label: "最多几条", defaultValue: "5")
                ],
                isFavorite: false
            )
        ]
    }
}
