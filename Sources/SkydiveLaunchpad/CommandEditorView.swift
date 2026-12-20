import SwiftUI

struct CommandEditorView: View {
    @State private var draft: QuickCommand
    @State private var validationMessage: String?

    let onSave: (QuickCommand) -> Void
    let onCancel: () -> Void

    init(command: QuickCommand, onSave: @escaping (QuickCommand) -> Void, onCancel: @escaping () -> Void) {
        _draft = State(initialValue: command)
        self.onSave = onSave
        self.onCancel = onCancel
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(draft.title == "新建常用指令" ? "新建常用指令" : "编辑指令")
                        .font(.title2.weight(.bold))
                    Text("设置入口、参数和要交给 Skydive 的任务描述。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("取消", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button("保存") { save() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(22)

            Form {
                Section("基本信息") {
                    TextField("指令名称", text: $draft.title)
                    TextField("一句话说明", text: $draft.summary)
                    TextField("分类", text: $draft.category)
                    TextField("目标网址或本地路径（可留空）", text: $draft.target)
                        .help("可以填写 https://…、/Applications/… 或 ~/Documents/…")
                }

                Section {
                    if draft.parameters.isEmpty {
                        Text("无参数。可以直接用这条指令，或添加变量来快速填写每次不同的信息。")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    ForEach($draft.parameters) { $parameter in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                TextField("变量名，例如 keyword", text: $parameter.key)
                                    .textFieldStyle(.roundedBorder)
                                TextField("显示名称", text: $parameter.label)
                                    .textFieldStyle(.roundedBorder)
                                Button(role: .destructive) {
                                    remove(parameter.id)
                                } label: {
                                    Image(systemName: "minus.circle")
                                }
                                .buttonStyle(.plain)
                            }
                            TextField("默认值（可选）", text: $parameter.defaultValue)
                                .textFieldStyle(.roundedBorder)
                        }
                        .padding(.vertical, 4)
                    }

                    Button {
                        let index = draft.parameters.count + 1
                        draft.parameters.append(
                            CommandParameter(key: "value\(index)", label: "参数 \(index)")
                        )
                    } label: {
                        Label("添加参数", systemImage: "plus")
                    }
                } header: {
                    Text("每次执行时填写的参数")
                } footer: {
                    Text("在指令模板中用双大括号引用变量，例如 {{keyword}}。")
                }

                Section("Skydive 指令模板") {
                    TextEditor(text: $draft.promptTemplate)
                        .font(.system(.body, design: .rounded))
                        .frame(minHeight: 145)
                    Text("写清楚目标和完成标准即可。启动台会打开目标并复制生成后的指令，不会代替你启动或控制 Skydive。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Picker("风险级别", selection: $draft.riskLevel) {
                        ForEach(RiskLevel.allCases) { risk in
                            Text(risk.title).tag(risk)
                        }
                    }
                    Picker("执行模式", selection: $draft.executionMode) {
                        ForEach(ExecutionMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    Text("完成标准（Skydive 执行后用来检查结果）")
                        .font(.subheadline.weight(.medium))
                    TextEditor(text: $draft.completionCriteria)
                        .frame(minHeight: 68)
                    Text("写下怎样才算完成。高风险任务会强制先检查计划，再由你确认是否复制执行指令。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("完成标准与执行保护")
                }

                Section {
                    Toggle("加入收藏", isOn: $draft.isFavorite)
                }
            }
            .formStyle(.grouped)
            .padding(.horizontal, 12)
        .onChange(of: draft.riskLevel) { risk in
            if risk == .high { draft.executionMode = .reviewFirst }
        }
        }
        .frame(width: 700, height: 720)
        .alert("请检查指令", isPresented: Binding(
            get: { validationMessage != nil },
            set: { if !$0 { validationMessage = nil } }
        )) {
            Button("好", role: .cancel) { validationMessage = nil }
        } message: {
            Text(validationMessage ?? "")
        }
    }

    private func remove(_ id: UUID) {
        draft.parameters.removeAll { $0.id == id }
    }

    private func save() {
        draft.title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.promptTemplate = draft.promptTemplate.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.parameters = draft.parameters.map { parameter in
            var normalized = parameter
            normalized.key = normalized.normalizedKey
            normalized.label = normalized.label.trimmingCharacters(in: .whitespacesAndNewlines)
            return normalized
        }

        guard !draft.title.isEmpty else {
            validationMessage = "请填写指令名称。"
            return
        }
        guard !draft.promptTemplate.isEmpty else {
            validationMessage = "请填写 Skydive 指令模板。"
            return
        }
        if draft.riskLevel == .high { draft.executionMode = .reviewFirst }

        let keys = draft.parameters.map(\.normalizedKey)
        guard keys.allSatisfy({ !$0.isEmpty }) else {
            validationMessage = "每个参数都需要填写变量名。"
            return
        }
        guard Set(keys).count == keys.count else {
            validationMessage = "变量名不能重复。"
            return
        }
        onSave(draft)
    }
}
