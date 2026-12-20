import Combine
import Foundation

@MainActor
final class CommandStore: ObservableObject {
    @Published private(set) var commands: [QuickCommand] = []
    @Published private(set) var runs: [TaskRunRecord] = []
    @Published private(set) var persistenceError: String?

    private let fileURL: URL
    private let runsURL: URL

    init() {
        let supportDirectory = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0].appendingPathComponent("Skydive Launchpad", isDirectory: true)
        fileURL = supportDirectory.appendingPathComponent("commands.json")
        runsURL = supportDirectory.appendingPathComponent("task-runs.json")

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? decoder.decode([QuickCommand].self, from: data) {
            commands = decoded
        } else if FileManager.default.fileExists(atPath: fileURL.path) {
            commands = QuickCommand.examples()
            persistenceError = "现有指令文件无法读取；已载入示例，原文件未被覆盖。"
        } else {
            commands = QuickCommand.examples()
            persist()
        }

        if let data = try? Data(contentsOf: runsURL),
           let decodedRuns = try? decoder.decode([TaskRunRecord].self, from: data) {
            runs = decodedRuns
        }
    }

    var categories: [String] {
        Array(Set(commands.map { $0.category.trimmingCharacters(in: .whitespacesAndNewlines) }))
            .filter { !$0.isEmpty }
            .sorted()
    }

    func upsert(_ command: QuickCommand) {
        var normalized = command
        normalized.title = normalized.title.trimmingCharacters(in: .whitespacesAndNewlines)
        normalized.category = normalized.category.trimmingCharacters(in: .whitespacesAndNewlines)
        if normalized.category.isEmpty { normalized.category = "常用" }
        normalized.parameters = normalized.parameters.map { parameter in
            var copy = parameter
            copy.key = copy.normalizedKey
            copy.label = copy.label.trimmingCharacters(in: .whitespacesAndNewlines)
            return copy
        }

        if let index = commands.firstIndex(where: { $0.id == normalized.id }) {
            commands[index] = normalized
        } else {
            commands.insert(normalized, at: 0)
        }
        persist()
    }

    func delete(_ command: QuickCommand) {
        commands.removeAll { $0.id == command.id }
        persist()
    }

    func toggleFavorite(_ command: QuickCommand) {
        guard let index = commands.firstIndex(where: { $0.id == command.id }) else { return }
        commands[index].isFavorite.toggle()
        persist()
    }

    func recordLaunch(_ command: QuickCommand) {
        guard let index = commands.firstIndex(where: { $0.id == command.id }) else { return }
        commands[index].launchCount += 1
        commands[index].lastUsedAt = Date()
        persist()
    }

    func recordRun(_ record: TaskRunRecord) {
        runs.insert(record, at: 0)
        runs = Array(runs.prefix(250))
        do {
            try FileManager.default.createDirectory(
                at: runsURL.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            try JSONEncoder.pretty.encode(runs).write(to: runsURL, options: .atomic)
        } catch {
            persistenceError = "无法保存任务记录：\(error.localizedDescription)"
        }
    }

    func exportTemplates() throws -> Data {
        let bundle = TemplateBundle(commands: commands.map(QuickCommandTemplate.init))
        return try JSONEncoder.pretty.encode(bundle)
    }

    @discardableResult
    func importTemplates(_ data: Data) throws -> Int {
        let bundle = try JSONDecoder.iso8601.decode(TemplateBundle.self, from: data)
        guard bundle.schemaVersion == 1 else {
            throw TemplateImportError.unsupportedVersion(bundle.schemaVersion)
        }
        guard !bundle.commands.isEmpty else { throw TemplateImportError.empty }

        for template in bundle.commands {
            let existingIndex = commands.firstIndex(where: { $0.id == template.id })
            let existing = existingIndex.map { commands[$0] }
            let command = template.makeCommand(keeping: existing)
            if let existingIndex {
                commands[existingIndex] = command
            } else {
                commands.insert(command, at: 0)
            }
        }
        persist()
        return bundle.commands.count
    }

    private func persist() {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder.pretty.encode(commands)
            try data.write(to: fileURL, options: .atomic)
            persistenceError = nil
        } catch {
            persistenceError = "无法保存常用指令：\(error.localizedDescription)"
        }
    }
}

private extension JSONEncoder {
    static var pretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

private extension JSONDecoder {
    static var iso8601: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

enum TemplateImportError: LocalizedError {
    case unsupportedVersion(Int)
    case empty

    var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let version): return "不支持的模板文件版本：\(version)。"
        case .empty: return "模板文件中没有可导入的指令。"
        }
    }
}
