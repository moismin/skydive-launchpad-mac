import AppKit
import SwiftUI

struct CommandRunView: View {
    let command: QuickCommand
    let onStart: (String, Bool) -> Void
    let onCancel: () -> Void

    @State private var values: [UUID: String]

    init(command: QuickCommand, onStart: @escaping (String, Bool) -> Void, onCancel: @escaping () -> Void) {
        self.command = command
        self.onStart = onStart
        self.onCancel = onCancel
        _values = State(initialValue: Dictionary(
            uniqueKeysWithValues: command.parameters.map { ($0.id, $0.defaultValue) }
        ))
    }

    private var renderedPrompt: String {
        command.renderPrompt(values: values)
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
                    Text(renderedPrompt)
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

            HStack {
                Button("只复制指令") {
                    onStart(renderedPrompt, false)
                }
                .buttonStyle(.bordered)

                Spacer()

                Button(command.target.isEmpty ? "复制指令" : "打开目标并复制") {
                    onStart(renderedPrompt, true)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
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
