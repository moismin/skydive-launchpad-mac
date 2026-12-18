import Combine
import Foundation

@MainActor
final class CommandStore: ObservableObject {
    @Published private(set) var commands: [QuickCommand] = []
    @Published private(set) var persistenceError: String?

    private let fileURL: URL

    init() {
        let supportDirectory = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0].appendingPathComponent("Skydive Launchpad", isDirectory: true)
        fileURL = supportDirectory.appendingPathComponent("commands.json")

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
