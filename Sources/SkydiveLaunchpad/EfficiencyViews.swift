import SwiftUI

struct ActiveSessionBanner: View {
    let session: ActiveTaskSession
    let onStart: () -> Void
    let onPause: () -> Void
    let onAddRework: () -> Void
    let onFinish: (Bool) -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            HStack(spacing: 14) {
                Image(systemName: "timer")
                    .font(.title3)
                    .foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 4) {
                    Text("任務計時：\(Self.format(session.elapsed(at: timeline.date)))")
                        .font(.subheadline.weight(.semibold))
                    Text("\(session.command.title)　·　返工 \(session.reworkCount) 次　·　手動記錄，不是 Skydive 额度账单")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 6)
                if session.runningSince == nil {
                    Button("開始計時", action: onStart)
                        .buttonStyle(.borderedProminent)
                } else {
                    Button("暫停", action: onPause)
                        .buttonStyle(.bordered)
                }
                Button("＋ 返工", action: onAddRework)
                    .buttonStyle(.bordered)
                Menu("結束任務") {
                    Button("標記已完成") { onFinish(true) }
                    Button("標記未完成") { onFinish(false) }
                }
            }
            .padding(14)
            .background(.blue.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.blue.opacity(0.16), lineWidth: 1))
        }
    }

    static func format(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }
}

struct MetricsDashboard: View {
    let runs: [TaskRunRecord]

    private var completedCount: Int { runs.filter(\.completed).count }
    private var elapsed: Int { runs.reduce(0) { $0 + $1.elapsedSeconds } }
    private var reworks: Int { runs.reduce(0) { $0 + $1.reworkCount } }
    private var completionRate: String {
        guard !runs.isEmpty else { return "—" }
        return "\(Int((Double(completedCount) / Double(runs.count) * 100).rounded()))%"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("效率反馈")
                .font(.title2.weight(.bold))
            Text("以下数据由你在启动台中手动记录，用于观察工作流；不是 Skydive 的 Token 或额度账单。")
                .font(.callout)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                MetricPill(title: "已记录任务", value: "\(runs.count)", icon: "checklist")
                MetricPill(title: "完成率", value: completionRate, icon: "checkmark.circle")
                MetricPill(title: "累计计时", value: ActiveSessionBanner.format(elapsed), icon: "timer")
                MetricPill(title: "返工次数", value: "\(reworks)", icon: "arrow.uturn.backward")
            }

            if runs.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "chart.bar").font(.system(size: 32)).foregroundStyle(.secondary)
                    Text("还没有任务记录").font(.headline)
                    Text("执行任务后，手动计时并标记完成情况，记录会显示在这里。")
                        .font(.callout).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(runs.prefix(50)) { run in
                    HStack(spacing: 12) {
                        Image(systemName: run.completed ? "checkmark.circle.fill" : "minus.circle")
                            .foregroundStyle(run.completed ? .green : .secondary)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(run.commandTitle).font(.subheadline.weight(.medium))
                            Text(run.startedAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(ActiveSessionBanner.format(run.elapsedSeconds))
                            .font(.caption.monospacedDigit())
                        Text("返工 \(run.reworkCount)")
                            .font(.caption).foregroundStyle(.secondary)
                        Text(run.completed ? "已完成" : "未完成")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(run.completed ? .green : .orange)
                    }
                    .padding(.vertical, 3)
                }
                .listStyle(.inset)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 4)
    }
}
