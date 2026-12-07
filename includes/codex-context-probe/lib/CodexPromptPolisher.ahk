JsonEscape(text) {
    escaped := StrReplace(String(text), "\", "\\")
    escaped := StrReplace(escaped, '"', '\"')
    escaped := StrReplace(escaped, "`r", "\r")
    escaped := StrReplace(escaped, "`n", "\n")
    escaped := StrReplace(escaped, "`t", "\t")
    safe := ""
    Loop Parse, escaped {
        code := Ord(A_LoopField)
        safe .= (code < 32) ? Format("\u{:04x}", code) : A_LoopField
    }
    return safe
}

ParseThreadTsv(text) {
    threads := []
    for line in StrSplit(String(text), "`n", "`r") {
        if (Trim(line) = "")
            continue
        fields := StrSplit(line, "`t", "", 4)
        if (fields.Length < 4)
            continue
        threads.Push({
            id: fields[1],
            name: fields[2],
            updatedAt: fields[3],
            cwd: fields[4]
        })
    }
    return threads
}

GetModeTemplates(mode) {
    switch mode {
        case "system":
            return [
                { id: "general-optimize", label: "通用优化" },
                { id: "analytical-optimize", label: "分析式结构优化" },
                { id: "soul-hermes-compose", label: "Hermes-SOUL" },
                { id: "soul-openclaw-compose", label: "OpenClaw-SOUL" }
            ]
        case "user":
            return [
                { id: "user-prompt-basic", label: "基础优化" },
                { id: "user-prompt-professional", label: "专业优化" },
                { id: "user-prompt-planning", label: "步骤化规划" }
            ]
        case "iterate":
            return [
                { id: "iterate", label: "通用迭代" },
                { id: "soul-iterate", label: "SOUL 定向迭代" }
            ]
        default:
            throw Error("Unknown mode: " mode)
    }
}

GetDefaultTemplateId(mode) {
    switch mode {
        case "system":
            return "general-optimize"
        case "user":
            return "user-prompt-professional"
        case "iterate":
            return "iterate"
        default:
            throw Error("Unknown mode: " mode)
    }
}

GetModeId(label) {
    switch label {
        case "系统提示词":
            return "system"
        case "用户提示词":
            return "user"
        case "迭代提示词":
            return "iterate"
        default:
            throw Error("Unknown mode label: " label)
    }
}

GetLevelId(label) {
    switch label {
        case "轻量":
            return "light"
        case "标准":
            return "standard"
        case "深入":
            return "deep"
        default:
            throw Error("Unknown optimization level: " label)
    }
}

BuildRequestJson(
    threadId,
    recentTurns,
    mode,
    templateId,
    level,
    targetPrompt,
    previousPrompt,
    iterateInput,
    config
) {
    normalized := NormalizePolisherConfig(config)
    return "{"
        . '"threadId":"' JsonEscape(threadId) '",'
        . '"recentTurns":' String(recentTurns) ","
        . '"mode":"' JsonEscape(mode) '",'
        . '"templateId":"' JsonEscape(templateId) '",'
        . '"level":"' JsonEscape(level) '",'
        . '"targetPrompt":"' JsonEscape(targetPrompt) '",'
        . '"previousPrompt":"' JsonEscape(previousPrompt) '",'
        . '"iterateInput":"' JsonEscape(iterateInput) '",'
        . '"model":"' JsonEscape(normalized.model) '",'
        . '"baseUrl":"' JsonEscape(normalized.baseUrl) '",'
        . '"thinkingMode":' (normalized.thinkingMode ? "true" : "false") ","
        . '"temperature":' String(normalized.temperature) ","
        . '"maxInputChars":' String(normalized.maxInputChars) ","
        . '"maxOutputTokens":' String(normalized.maxOutputTokens) ","
        . '"timeoutMs":' String(normalized.timeoutMs) ","
        . '"contextAware":' (normalized.contextAware ? "true" : "false") ","
        . '"contextMaxMessages":' String(normalized.contextMaxMessages) ","
        . '"contextMaxChars":' String(normalized.contextMaxChars)
        . "}"
}

FindNodeExecutable() {
    candidates := [
        EnvGet("NODE_EXE"),
        A_ProgramFiles "\nodejs\node.exe",
        EnvGet("ProgramFiles(x86)") "\nodejs\node.exe"
    ]
    for candidate in candidates {
        if (candidate != "" && FileExist(candidate))
            return candidate
    }
    throw Error("Node.js was not found. Set NODE_EXE to node.exe.")
}

GetToolPaths(baseDirectory) {
    return Map(
        "probe", baseDirectory "\probe.mjs",
        "worker", baseDirectory "\deepseek-worker.mjs",
        "catalog", baseDirectory "\prompt-catalog.json"
    )
}

QuoteArg(value) {
    return '"' StrReplace(String(value), '"', '""') '"'
}

TempFilePath(prefix, extension) {
    return A_Temp "\" prefix "-" A_TickCount "-" Random(100000, 999999) "." extension
}

RunCommandWait(commandLine, stdoutPath, stderrPath) {
    cmdLine := A_ComSpec
        . ' /d /s /c "'
        . commandLine
        . ' > "' stdoutPath '"'
        . ' 2> "' stderrPath '"'
        . '"'
    return RunWait(cmdLine, A_ScriptDir, "Hide")
}

StartHiddenProcess(commandLine) {
    pid := 0
    Run(commandLine, A_ScriptDir, "Hide", &pid)
    if !pid
        throw Error("Unable to start background process.")
    return pid
}

GetDefaultPolisherConfig() {
    return {
        model: "deepseek-flash",
        baseUrl: "https://api.deepseek.com",
        thinkingMode: true,
        temperature: 0.3,
        maxInputChars: 12000,
        maxOutputTokens: 8192,
        timeoutMs: 60000,
        contextAware: true,
        contextMaxMessages: 8,
        contextMaxChars: 4000
    }
}

LoadPolisherConfig(path) {
    defaults := GetDefaultPolisherConfig()
    if !FileExist(path) {
        SavePolisherConfig(path, defaults)
        return defaults
    }
    return {
        model: IniRead(path, "DeepSeek", "Model", defaults.model),
        baseUrl: IniRead(path, "DeepSeek", "BaseUrl", defaults.baseUrl),
        thinkingMode: IniRead(path, "DeepSeek", "ThinkingMode", "1") = "1",
        temperature: ClampDecimal(IniRead(path, "DeepSeek", "Temperature", defaults.temperature), 0, 1, defaults.temperature),
        maxInputChars: ClampInteger(IniRead(path, "Limits", "MaxInputChars", defaults.maxInputChars), 200, 200000, defaults.maxInputChars),
        maxOutputTokens: ClampInteger(IniRead(path, "Limits", "MaxOutputTokens", defaults.maxOutputTokens), 256, 32768, defaults.maxOutputTokens),
        timeoutMs: ClampInteger(IniRead(path, "Limits", "TimeoutMs", defaults.timeoutMs), 5000, 600000, defaults.timeoutMs),
        contextAware: IniRead(path, "Context", "Aware", "1") = "1",
        contextMaxMessages: ClampInteger(IniRead(path, "Context", "MaxMessages", defaults.contextMaxMessages), 0, 50, defaults.contextMaxMessages),
        contextMaxChars: ClampInteger(IniRead(path, "Context", "MaxChars", defaults.contextMaxChars), 0, 100000, defaults.contextMaxChars)
    }
}

SavePolisherConfig(path, config) {
    normalized := NormalizePolisherConfig(config)
    IniWrite(normalized.model, path, "DeepSeek", "Model")
    IniWrite(normalized.baseUrl, path, "DeepSeek", "BaseUrl")
    IniWrite(normalized.thinkingMode ? "1" : "0", path, "DeepSeek", "ThinkingMode")
    IniWrite(Format("{:.2f}", normalized.temperature), path, "DeepSeek", "Temperature")
    IniWrite(String(normalized.maxInputChars), path, "Limits", "MaxInputChars")
    IniWrite(String(normalized.maxOutputTokens), path, "Limits", "MaxOutputTokens")
    IniWrite(String(normalized.timeoutMs), path, "Limits", "TimeoutMs")
    IniWrite(normalized.contextAware ? "1" : "0", path, "Context", "Aware")
    IniWrite(String(normalized.contextMaxMessages), path, "Context", "MaxMessages")
    IniWrite(String(normalized.contextMaxChars), path, "Context", "MaxChars")
    return normalized
}

NormalizePolisherConfig(config) {
    defaults := GetDefaultPolisherConfig()
    model := Trim(String(config.model))
    baseUrl := Trim(String(config.baseUrl))
    if (model = "")
        model := defaults.model
    if (baseUrl = "")
        baseUrl := defaults.baseUrl
    return {
        model: model,
        baseUrl: baseUrl,
        thinkingMode: config.thinkingMode ? true : false,
        temperature: RequireDecimal(config.temperature, 0, 1, "温度"),
        maxInputChars: RequireInteger(config.maxInputChars, 200, 200000, "输入字符上限"),
        maxOutputTokens: RequireInteger(config.maxOutputTokens, 256, 32768, "输出 token 上限"),
        timeoutMs: RequireInteger(config.timeoutMs, 5000, 600000, "超时"),
        contextAware: config.contextAware ? true : false,
        contextMaxMessages: RequireInteger(config.contextMaxMessages, 0, 50, "上下文消息数"),
        contextMaxChars: RequireInteger(config.contextMaxChars, 0, 100000, "上下文字符数")
    }
}

RequireDecimal(value, minValue, maxValue, label) {
    number := Trim(String(value)) + 0
    if (!IsNumber(Trim(String(value))) || number < minValue || number > maxValue)
        throw Error(label " 必须在 " minValue "–" maxValue " 之间。")
    return number
}

RequireInteger(value, minValue, maxValue, label) {
    number := Trim(String(value)) + 0
    if (!IsNumber(Trim(String(value))) || number != Floor(number) || number < minValue || number > maxValue)
        throw Error(label " 必须是 " minValue "–" maxValue " 之间的整数。")
    return number
}

ClampDecimal(value, minValue, maxValue, fallback) {
    if !IsNumber(Trim(String(value)))
        return fallback
    return Min(Max(Trim(String(value)) + 0, minValue), maxValue)
}

ClampInteger(value, minValue, maxValue, fallback) {
    if !IsNumber(Trim(String(value)))
        return fallback
    number := Trim(String(value)) + 0
    if (number != Floor(number))
        return fallback
    return Min(Max(number, minValue), maxValue)
}
