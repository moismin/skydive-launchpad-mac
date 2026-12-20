# Skydive Launchpad for Mac

一个原生 macOS 任务启动台：把常用任务做成可编辑的卡片，打开目标页面或本地路径，填写少量变量，然后把生成后的短指令复制给 Skydive。

## 当前版本做什么

- 按分类查看、搜索和收藏常用任务
- 新建、编辑、删除任务模板和变量
- 为每条任务设置完成标准、风险级别和执行模式
- 高风险任务强制先复制只读检查指令；检查后由用户手动确认，再复制执行指令
- 保存网址或本地文件/应用路径作为任务入口
- 根据本次填写的变量生成指令
- 一键打开目标并复制指令，或只复制指令
- 手动计时、标记返工次数以及完成/未完成
- 导入/导出版本化 JSON 模板，与 Windows 版交换个人工作流
- 在本机 `~/Library/Application Support/Skydive Launchpad/commands.json` 保存配置
- `⌘F` 搜索，`⌘N` 新建

启动台不接管鼠标，也不自动启动或控制 Skydive。当前公开的 Skydive 帮助文档没有提供供第三方应用派发任务的接口，因此交接步骤保留为用户启动 Skydive 并粘贴指令。这样也避免启动台与 Skydive 同时争用键盘或鼠标。

任务运行记录保存在同一应用支持目录中的 `task-runs.json`，不包含在模板导出文件中。计时和完成率反映用户手动记录的工作流数据，不是 Skydive Token 或额度统计。模板导出使用 `schemaVersion: 1`，JSON 字段采用 lower camel case，风险值为 `low` / `medium` / `high`，执行模式为 `direct` / `reviewFirst`，与 Windows 版共用。

## 在 Mac 上构建

需要 macOS 13 或更高版本，以及 Xcode Command Line Tools（提供 `swiftc`）。在终端运行：

```bash
cd mac-skydive-launchpad
chmod +x build_app.sh
./build_app.sh
open "build/Skydive Launchpad.app"
```

也可以在 macOS 上运行 `swift build` 编译 Swift Package 的可执行目标。

## 使用

1. 选择一张任务卡，填写本次任务参数。
2. 检查生成的指令。
3. 选择“打开目标并复制”或“只复制指令”。
4. 启动 Skydive，将指令粘贴到输入框，再由 Skydive 执行。
5. 任务完成后按需停止 Skydive 的聆听，避免空闲聆听继续计入使用量。

目标支持 `https://` / `http://` / `file://` 地址，以及本地路径（支持 `~`）。指令模板用 `{{变量名}}` 引用参数，例如 `{{keyword}}`。

## 额度与统计边界

启动台能统计常用指令的使用次数，但不能读取 Skydive 的 Token 或额度账单。Skydive 的公开帮助说明将额度与聆听、操作时间关联；短模板的价值主要是减少反复描述和任务耗时，不应被当成精确的 Token 节省计量。

## 目标平台

这是 Mac 版原型。Skydive 官方帮助说明目前要求 macOS 26 或更高版本；本启动台的最低系统版本是 macOS 13。
