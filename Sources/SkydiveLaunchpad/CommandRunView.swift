import AppKit
import SwiftUI

struct CommandRunView: View {
    let command: QuickCommand
    let onStart: (String, Bool, HandoffStage) -> Bool
    let onCancel: () -> Void

    @State private var values: [UUID: String]
    @State private var reviewPrepared = false

    init(command: QuickCommand, onStart: @escaping (String, Bool, HandoffStage) -> Bool, onCancel: @escaping () -> Void) {
        self.command = command
        self.onStart = onStart
        self.onCancel = onCancel
        _values = State(initialValue: Dictionary(
            uniqueKeysWithValues: command.parameters.map { ($0.id, $0.defaultValue) }
        ))
    }

    private var renderedPrompt: String {
        var prompt = command.renderPrompt(values: values)
        if !command.completionCriteria.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            prompt += "\n\n完成标准：\(command.completionCriteria)"
        }
        return prompt
    }

    private var reviewPrompt: String {
        "请先检查当前界面和以下任务，暂时不要修改、发送、发布、移动或删除任何内容。先简要说明你找到的目标、计划执行的步骤、可能影响的对象，以及完成后如何核验。等待我明确批准后再执行。\n\n风险级别：\(command.riskLevel.title)\n任务：\(renderedPrompt)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(command.title)
                        .font(.title2.weight(.bold))
                    Text(command.summary.isEmpty ? command.category : command.summary)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("关闭", action: onCancel)
                    .keyboardShortcut(.cancelAction)
            }

            if !command.target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Label(command.target, systemImage: "arrow.up.right.square")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .textSelection(.enabled)
            }

            if !command.parameters.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("本次任务参数")
                        .font(.headline)
                    ForEach(command.parameters) { parameter in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(parameter.label.isEmpty ? parameter.key : parameter.label)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField("填写\(parameter.label.isEmpty ? parameter.key : parameter.label)", text: valueBinding(for: parameter))
                                .textFieldStyle(.roundedBorder)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("生成后的指令")
                        .font(.headline)
                    Spacer()
                    Text("可在交接前检查")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                ScrollView {
                    Text(command.requiresReview && !reviewPrepared ? reviewPrompt : renderedPrompt)
                        .font(.system(.body, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding(12)
                }
                .frame(minHeight: 100, maxHeight: 180)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(.quaternary, lineWidth: 1))
            }

            HStack {
                Text("启动台会准备目标和剪贴板；请你启动 Skydive 并粘贴指令。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
            }

            if command.requiresReview && !reviewPrepared {
                HStack {
                    Button("只复制检查指令") {
                        if onStart(reviewPrompt, false, .review) { reviewPrepared = true }
                    }
                    .buttonStyle(.bordered)
                    Spacer()
                    Button(command.target.isEmpty ? "复制检查指令" : "打开目标并检查") {
                        if onStart(reviewPrompt, true, .review) { reviewPrepared = true }
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                }
            } else if command.requiresReview {
                VStack(alignment: .leading, spacing: 10) {
                    Label("先在 Skydive 中检查计划；确认后再复制执行指令。", systemImage: "checkmark.shield")
                        .font(.callout)
                        .foregroundStyle(.orange)
                    HStack {
                        Spacer()
                        Button("我已检查，复制执行指令") {
                            onStart(renderedPrompt, false, .execute)
                        }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut(.defaultAction)
                    }
                }
            } else {
                HStack {
                    Button("只复制指令") {
                        onStart(renderedPrompt, false, .execute)
                    }
                    .buttonStyle(.bordered)
                    Spacer()
                    Button(command.target.isEmpty ? "复制指令" : "打开目标并复制") {
                        onStart(renderedPrompt, true, .execute)
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(24)
        .frame(width: 590)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func valueBinding(for parameter: CommandParameter) -> Binding<String> {
        Binding(
            get: { values[parameter.id] ?? parameter.defaultValue },
            set: { values[parameter.id] = $0 }
        )
    }
}
