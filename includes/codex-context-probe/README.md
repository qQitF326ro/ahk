# Codex Prompt Polish

一个在 ChatGPT 桌面端使用的提示词润色工具。AutoHotkey v2 提供热键和 GUI，Node.js 负责只读读取 Codex 会话、组装上下文并调用 DeepSeek。

## 功能

- 热键仅限 `ChatGPT.exe` 活动窗口
- 默认选择最新普通 Codex 用户会话
- 下拉切换其他会话
- 系统提示词模板 4 套
- 用户提示词模板 3 套
- 迭代提示词模板 2 套
- 轻量、标准、深入三档优化程度
- 自动读取所选会话最近几条 user/assistant 消息
- 从剪贴板载入待增强草稿，不再把最近用户消息冒充成草稿
- 可补全“它 / 这个 / 上述”等指代和省略的任务背景
- 本地 INI 持久化模型、上下文、输入/输出与温度设置
- 后台调用 DeepSeek，GUI 不会因等待 API 而冻结
- 复制结果，或粘贴回 ChatGPT 当前输入框，不自动发送
- 用当前结果直接进入下一轮迭代

## 文件

- `CodexPromptPolisher.ahk`：AHK v2 入口、热键和 GUI
- `lib\CodexPromptPolisher.ahk`：纯函数、路径和命令辅助
- `CodexPromptPolisher.test.ahk`：无 GUI、无真实热键的 AHK 自测
- `CodexPromptPolisher.ini`：首次运行时生成的本地持久化设置
- `probe.mjs`：只读会话探测、TSV 列表和上下文统计
- `deepseek-worker.mjs`：读取上下文、组装提示词并调用 DeepSeek
- `polisher.mjs`：模板渲染和上下文消息构造
- `deepseek.mjs`：DeepSeek HTTP 客户端
- `prompt-catalog.json`：从原仓库生成的模板目录

## 要求

- Node.js 22.5 或更高版本
- AutoHotkey v2
- 桌面端 Codex 已产生本地会话
- 环境变量 `DEEPSEEK_API_KEY`

默认读取：

```text
%USERPROFILE%\.codex
```

可通过 `CODEX_HOME` 修改 Codex 数据目录。

## 配置 API

必须先设置环境变量：

```text
DEEPSEEK_API_KEY=你的 API Key
```

默认：

```text
https://api.deepseek.com/chat/completions
model: deepseek-flash
```

可选覆盖：

```text
DEEPSEEK_BASE_URL
DEEPSEEK_MODEL
```

当前版本已默认使用：

```text
DEEPSEEK_BASE_URL=https://api.deepseek.com
DEEPSEEK_MODEL=deepseek-flash
```

因此通常只需要配置 `DEEPSEEK_API_KEY`。如需为当前 Windows 用户持久设置另外两个变量：

```powershell
[Environment]::SetEnvironmentVariable(
    "DEEPSEEK_BASE_URL",
    "https://api.deepseek.com",
    "User"
)
[Environment]::SetEnvironmentVariable(
    "DEEPSEEK_MODEL",
    "deepseek-flash",
    "User"
)
```

也可以只在启动 AHK 的当前 PowerShell 会话中设置：

```powershell
$env:DEEPSEEK_BASE_URL = "https://api.deepseek.com"
$env:DEEPSEEK_MODEL = "deepseek-flash"
```

修改用户环境变量后，需要重新启动 AHK 脚本，使其子进程继承新值。

AHK 不读取、解析或记录 API Key。worker 从继承的进程环境直接使用该变量，并只把它放在 Authorization 请求头中。

GUI 中保存的 `Model` 和 `BaseUrl` 会写入本地 INI 并随请求发送；环境变量 `DEEPSEEK_MODEL` 和 `DEEPSEEK_BASE_URL` 只作为 worker 未收到显式值时的后备。

请求结构遵循 DeepSeek 官方的无状态多轮对话方式：每次请求发送一个 system 指令、按原顺序排列的 user/assistant 历史，以及本次待优化 user 消息。官方指南：

```text
https://api-docs.deepseek.com/zh-cn/guides/multi_round_chat
```

AHK 写出的请求文件可能包含 UTF-8 BOM；worker 会在 JSON 解析前自动移除 BOM。

如果 AHK 启动后才新增或修改环境变量，需要重启 AHK 脚本。

## 启动

```powershell
& "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" `
  "C:\Users\Administrator\Documents\Codex\2026-12-05\https-github-com-benrong2048-boop-dsh\outputs\codex-context-probe\CodexPromptPolisher.ahk"
```

切回 ChatGPT 桌面端，按：

```text
Ctrl+Alt+P
```

热键范围：

```autohotkey
#HotIf WinActive("ahk_exe ChatGPT.exe")
^!p:: OpenPromptPolish()
#HotIf
```

## 使用

1. 打开 GUI 后自动载入最近 30 个普通 Codex 用户会话。
2. 默认选择最新会话，也可从下拉框切换。
3. 选择提示词类型，模板列表会自动切换。
4. 选择轻量、标准或深入。
5. 在 ChatGPT 输入框复制待增强草稿，点击“载入剪贴板”；也可以直接在 GUI 文本框输入。
6. 点击“生成提示词”。
7. 使用“复制结果”或“粘贴到 ChatGPT”。
8. 点击“用结果继续迭代”进入下一版。

“粘贴到 ChatGPT”只执行粘贴，不发送消息。请先把光标放入 ChatGPT 输入框。

## 持久化设置

点击 GUI 右下角“设置”，修改后点击“保存”。配置保存在脚本同目录：

```text
CodexPromptPolisher.ini
```

默认值参考 `surfishs/dsh-prompt-enhance`：

| 设置 | 默认 | 范围/说明 |
| --- | ---: | --- |
| `Model` | `deepseek-flash` | DeepSeek 模型 |
| `BaseUrl` | `https://api.deepseek.com` | API 服务地址 |
| `ThinkingMode` | 开启 | 选择 `thinking.enabled/disabled` |
| `Temperature` | `0.30` | `0–1`；思考模式下 API 会忽略 |
| `MaxInputChars` | `12000` | `200–200000`，超限本地拒绝 |
| `MaxOutputTokens` | `8192` | `256–32768`，映射为 `max_tokens` |
| `TimeoutMs` | `60000` | `5000–600000` |
| `ContextAware` | 开启 | 是否发送对话上下文 |
| `MaxMessages` | `8` | `0–50`，0 表示不使用 |
| `MaxChars` | `4000` | `0–100000`，0 表示不使用 |

API Key 不会写入该文件。

## 模板

系统提示词：

- 通用优化（默认）
- 分析式结构优化
- Hermes-SOUL
- OpenClaw-SOUL

用户提示词：

- 基础优化
- 专业优化（默认）
- 步骤化规划

迭代提示词：

- 通用迭代（默认）
- SOUL 定向迭代

默认映射与原仓库一致：

```text
system  -> general-optimize
user    -> user-prompt-professional
iterate -> iterate
```

模板正文保存在 `prompt-catalog.json`，来源：

```text
https://github.com/benrong2048-boop/dsh-prompt-polish
```

## 上下文规则

发送给 DeepSeek：

- 用户消息
- 助手 `final_answer`
- 旧格式中没有 `phase` 的助手消息

不发送：

- 助手 `commentary` 和 `partial_answer`
- reasoning
- commandExecution
- fileChange
- mcpToolCall
- 已归档、Guardian review、子代理及其他内部会话

默认最多使用 8 条 user/assistant 消息和 4000 字符。预算从最新消息向前计算，达到上限时优先保留最近内容。

若待优化文本就是会话中的最新用户消息，worker 会从上下文里移除这条重复消息，再把它作为独立目标提示词发送。

上下文只作为证据，不回放、不执行。草稿中的指代和省略背景仅在上下文明确支持时补全；证据不足时保留为待补充项。

## 只读探测

列出会话：

```powershell
node probe.mjs list
node probe.mjs list --json
node probe.mjs list --tsv
```

查看所选轮次的上下文统计，不显示正文：

```powershell
node probe.mjs inspect <会话ID> --recent-turns 6
node probe.mjs inspect <会话ID> --recent-turns 6 --json
```

AHK 使用 `list --tsv`，避免在 AutoHotkey 中实现 JSON 解析。

## 测试

Node：

```powershell
npm test
```

AHK 语法验证：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File "C:\Users\Administrator\.agents\skills\autohotkey-v2\scripts\Test-Ahk.ps1" `
  -ScriptPath ".\CodexPromptPolisher.ahk" `
  -Mode Validate
```

AHK 无副作用自测：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File "C:\Users\Administrator\.agents\skills\autohotkey-v2\scripts\Test-Ahk.ps1" `
  -ScriptPath ".\CodexPromptPolisher.test.ahk" `
  -Mode Run `
  -TimeoutSeconds 15
```

## 已知边界

- 只支持当前桌面端 Codex 的 SQLite 表结构。
- 不直接向 Codex 会话写入新轮次。
- 不操控 ChatGPT UI 自动发送消息。
- 不调用真实 DeepSeek API 的自测项使用本地模拟 HTTP 服务，避免产生费用。
- 当前热键为 `Ctrl+Alt+P`，仅在 `ChatGPT.exe` 活动时启用。
