import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var store = CommandStore()
    @State private var selectedSection = "all"
    @State private var searchText = ""
    @State private var editorCommand: QuickCommand?
    @State private var runningCommand: QuickCommand?
    @State private var notice: String?
    @State private var alertMessage: String?
    @State private var activeSession: ActiveTaskSession?
    @FocusState private var searchFocused: Bool

    private var visibleCommands: [QuickCommand] {
        store.commands
            .filter { command in
                switch selectedSection {
                case "favorites": return command.isFavorite
                case "all": return true
                default:
                    guard selectedSection.hasPrefix("category:") else { return true }
                    return command.category == String(selectedSection.dropFirst("category:".count))
                }
            }
            .filter { command in
                let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !query.isEmpty else { return true }
                return command.title.localizedCaseInsensitiveContains(query)
                    || command.summary.localizedCaseInsensitiveContains(query)
                    || command.category.localizedCaseInsensitiveContains(query)
                    || command.promptTemplate.localizedCaseInsensitiveContains(query)
            }
            .sorted {
                if $0.isFavorite != $1.isFavorite { return $0.isFavorite }
                if $0.launchCount != $1.launchCount { return $0.launchCount > $1.launchCount }
                return $0.title.localizedStandardCompare($1.title) == .orderedAscending
            }
    }

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            mainPanel
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 900, minHeight: 620)
        .sheet(item: $editorCommand) { command in
            CommandEditorView(
                command: command,
                onSave: { savedCommand in
                    store.upsert(savedCommand)
                    editorCommand = nil
                    notice = "已保存「\(savedCommand.title)」。"
                },
                onCancel: { editorCommand = nil }
            )
        }
        .sheet(item: $runningCommand) { command in
            CommandRunView(command: command) { prompt, shouldOpenTarget, stage in
                let accepted = prepareHandoff(command: command, prompt: prompt, shouldOpenTarget: shouldOpenTarget, stage: stage)
                if accepted && stage == .execute {
                    runningCommand = nil
                }
                return accepted
            } onCancel: {
                runningCommand = nil
            }
        }
        .alert("启动台", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Button("好", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private var sidebar: some View {
        List(selection: $selectedSection) {
            Section("工作台") {
                Label("全部指令", systemImage: "square.grid.2x2")
                    .tag("all")
                Label("收藏", systemImage: "star")
                    .tag("favorites")
                Label("效率反馈", systemImage: "chart.bar.xaxis")
                    .tag("metrics")
            }

            if !store.categories.isEmpty {
                Section("分类") {
                    ForEach(store.categories, id: \.self) { category in
                        Label(category, systemImage: "folder")
                            .tag("category:\(category)")
                    }
                }
            }

            Section {
                Label("本地保存", systemImage: "lock.shield")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Skydive")
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 5) {
                Text("任务启动台")
                    .font(.caption.weight(.semibold))
                Text("准备好页面和指令，再交给 Skydive。")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.quaternary.opacity(0.35))
        }
    }

    private var mainPanel: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(sectionTitle)
                        .font(.largeTitle.weight(.bold))
                    Text("打开常用入口，生成适合当前任务的短指令。")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    searchFocused = true
                } label: {
                    Label("搜索", systemImage: "magnifyingglass")
                }
                .keyboardShortcut("f", modifiers: .command)

                Button {
                    editorCommand = .blank()
                } label: {
                    Label("新建指令", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut("n", modifiers: .command)

                Menu {
                    Button("导出模板…", systemImage: "square.and.arrow.up", action: exportTemplates)
                    Button("导入模板…", systemImage: "square.and.arrow.down", action: importTemplates)
                } label: {
                    Label("模板", systemImage: "doc.on.doc")
                }
            }

            if selectedSection != "metrics" {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("搜索名称、分类或指令内容", text: $searchText)
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .background(.background, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.quaternary, lineWidth: 1))
            }

            HStack(spacing: 10) {
                MetricPill(title: "常用指令", value: "\(store.commands.count)", icon: "command")
                MetricPill(title: "已收藏", value: "\(store.commands.filter(\.isFavorite).count)", icon: "star.fill")
                Spacer()
                Text("⌘F 搜索　·　⌘N 新建")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            if let notice {
                Label(notice, systemImage: "checkmark.circle.fill")
                    .font(.callout)
                    .foregroundStyle(.green)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
            }

            if let activeSession {
                ActiveSessionBanner(
                    session: activeSession,
                    onStart: startSessionTimer,
                    onPause: pauseSessionTimer,
                    onAddRework: addSessionRework,
                    onFinish: finishSession
                )
            }

            if selectedSection == "metrics" {
                MetricsDashboard(runs: store.runs)
            } else if visibleCommands.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 34))
                        .foregroundStyle(.secondary)
                    Text("没有匹配的指令")
                        .font(.title3.weight(.semibold))
                    Text("换个关键词，或新建一条自己的常用指令。")
                        .foregroundStyle(.secondary)
                    Button("新建指令") { editorCommand = .blank() }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 255), spacing: 16)], spacing: 16) {
                        ForEach(visibleCommands) { command in
                            CommandCard(
                                command: command,
                                onRun: { runningCommand = command },
                                onToggleFavorite: { store.toggleFavorite(command) },
                                onEdit: { editorCommand = command },
                                onDelete: { store.delete(command) }
                            )
                        }
                    }
                    .padding(.bottom, 8)
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "info.circle")
                Text("启动台会打开目标并复制指令；Skydive 仍由你启动和确认。")
                Spacer()
                if let persistenceError = store.persistenceError {
                    Text(persistenceError)
                        .foregroundStyle(.red)
                        .lineLimit(1)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(26)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var sectionTitle: String {
        switch selectedSection {
        case "all": return "全部指令"
        case "favorites": return "收藏的指令"
        case "metrics": return "效率反馈"
        default: return String(selectedSection.dropFirst("category:".count))
        }
    }

    @discardableResult
    private func prepareHandoff(command: QuickCommand, prompt: String, shouldOpenTarget: Bool, stage: HandoffStage) -> Bool {
        guard !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            alertMessage = "这条指令还没有内容。请先编辑并填写指令模板。"
            return false
        }
        if stage == .execute, activeSession != nil {
            alertMessage = "当前还有一项未结束的任务。请先完成或结束计时，再开始下一项。"
            return false
        }

        var targetNote = ""
        if shouldOpenTarget, !command.target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if let openError = TargetOpener.open(command.target) {
                targetNote = "目标没有打开：\(openError)。"
            } else {
                targetNote = "已打开目标。"
            }
        }

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(prompt, forType: .string)

        if stage == .review {
            notice = targetNote + "检查指令已复制。请先在 Skydive 查看计划，确认后返回这里复制执行指令。"
        } else {
            store.recordLaunch(command)
            activeSession = ActiveTaskSession(command: command)
            notice = targetNote + "执行指令已复制。请在 Skydive 中粘贴并执行；完成后可在此手动计时和记录结果。"
        }
        if !targetNote.isEmpty && !targetNote.hasPrefix("已打开") {
            alertMessage = targetNote + "指令仍已复制到剪贴板。"
        }
        return true
    }

    private func startSessionTimer() {
        guard var session = activeSession else { return }
        if session.firstStartedAt == nil { session.firstStartedAt = Date() }
        session.runningSince = Date()
        activeSession = session
    }

    private func pauseSessionTimer() {
        guard var session = activeSession, let runningSince = session.runningSince else { return }
        session.accumulatedSeconds += max(0, Int(Date().timeIntervalSince(runningSince)))
        session.runningSince = nil
        activeSession = session
    }

    private func addSessionRework() {
        guard var session = activeSession else { return }
        session.reworkCount += 1
        activeSession = session
    }

    private func finishSession(_ completed: Bool) {
        guard let session = activeSession else { return }
        store.recordRun(TaskRunRecord(
            commandID: session.command.id,
            commandTitle: session.command.title,
            startedAt: session.firstStartedAt ?? Date(),
            elapsedSeconds: session.elapsed(),
            reworkCount: session.reworkCount,
            completed: completed
        ))
        activeSession = nil
        notice = completed ? "已记录任务完成。" : "已记录任务未完成。"
    }

    private func exportTemplates() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Skydive-Launchpad-Templates.json"
        panel.title = "导出常用指令模板"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try store.exportTemplates().write(to: url, options: .atomic)
            notice = "已导出 \(store.commands.count) 条模板；任务计时和返工记录不会导出。"
        } catch {
            alertMessage = "导出失败：\(error.localizedDescription)"
        }
    }

    private func importTemplates() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "导入常用指令模板"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let count = try store.importTemplates(Data(contentsOf: url))
            notice = "已导入或更新 \(count) 条模板。原有本机任务记录保持不变。"
        } catch {
            alertMessage = "导入失败：\(error.localizedDescription)"
        }
    }
}

struct MetricPill: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.tint)
            Text(value).fontWeight(.semibold)
            Text(title).foregroundStyle(.secondary)
        }
        .font(.caption)
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(.background, in: Capsule())
        .overlay(Capsule().stroke(.quaternary, lineWidth: 1))
    }
}

private struct CommandCard: View {
    let command: QuickCommand
    let onRun: () -> Void
    let onToggleFavorite: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                Label(command.category, systemImage: "folder")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(command.riskLevel.title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(riskColor)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(riskColor.opacity(0.10), in: Capsule())
                if command.requiresReview {
                    Text("先检查")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(.orange.opacity(0.10), in: Capsule())
                }
                Button(action: onToggleFavorite) {
                    Image(systemName: command.isFavorite ? "star.fill" : "star")
                        .foregroundStyle(command.isFavorite ? .yellow : .secondary)
                }
                .buttonStyle(.plain)
                .help(command.isFavorite ? "取消收藏" : "收藏指令")

                Menu {
                    Button(action: onEdit) {
                        Label("编辑", systemImage: "pencil")
                    }
                    Button(role: .destructive, action: onDelete) {
                        Label("删除", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(.secondary)
                        .frame(width: 22, height: 22)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }

            Button(action: onRun) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(command.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(command.summary.isEmpty ? "编辑这条卡片，写下它的用途。" : command.summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 38, alignment: .topLeading)
                    if !command.completionCriteria.isEmpty {
                        Text("完成：\(command.completionCriteria)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack {
                Label("\(command.launchCount) 次使用", systemImage: "clock.arrow.circlepath")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Spacer()
                Button(action: onRun) {
                    Label("准备任务", systemImage: "arrow.up.right")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.quaternary, lineWidth: 1))
    }

    private var riskColor: Color {
        switch command.riskLevel {
        case .low: return .green
        case .medium: return .orange
        case .high: return .red
        }
    }
}

private enum TargetOpener {
    static func open(_ rawTarget: String) -> String? {
        let target = rawTarget.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !target.isEmpty else { return nil }

        if let url = URL(string: target),
           let scheme = url.scheme?.lowercased(),
           ["https", "http", "file", "mailto"].contains(scheme) {
            return NSWorkspace.shared.open(url) ? nil : "macOS 未能打开这个地址。"
        }

        let expandedPath = (target as NSString).expandingTildeInPath
        guard FileManager.default.fileExists(atPath: expandedPath) else {
            return "请填写有效的网址或本地文件/应用路径。"
        }
        let url = URL(fileURLWithPath: expandedPath)
        return NSWorkspace.shared.open(url) ? nil : "macOS 未能打开这个路径。"
    }
}
