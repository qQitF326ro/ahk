#Include lib\CodexPromptPolisher.ahk

GetPromptPolisherToolDir() {
    return RegExReplace(A_LineFile, "\\[^\\]+$")
}

EnsureCodexPromptPolisherInitialized() {
    global APP
    if IsSet(APP) && IsObject(APP)
        return
    APP := {
        gui: "",
        chatGptHwnd: 0,
        threads: [],
        lastResult: "",
        pending: "",
        nodeExe: "",
        paths: "",
        configPath: "",
        config: "",
        settingsGui: ""
    }
    try {
        InitializeApp()
        OnExit(OnAppExit)
    } catch {
        APP := ""
        throw
    }
}

InitializeApp() {
    global APP
    toolDir := GetPromptPolisherToolDir()
    APP.nodeExe := FindNodeExecutable()
    APP.paths := GetToolPaths(toolDir)
    APP.configPath := toolDir "\CodexPromptPolisher.ini"
    APP.config := LoadPolisherConfig(APP.configPath)
    for key, path in APP.paths {
        if !FileExist(path)
            throw Error("Missing " key " file: " path)
    }
}

OpenPromptPolish() {
    global APP
    EnsureCodexPromptPolisherInitialized()
    APP.chatGptHwnd := WinExist("A")
    isNewGui := !APP.gui
    if isNewGui
        BuildGui()
    if (isNewGui || APP.threads.Length = 0)
        RefreshThreads()
    APP.gui.Show("w900 h840")
    APP.gui.Opt("+AlwaysOnTop")
}

BuildGui() {
    global APP
    polishGui := Gui("+AlwaysOnTop", "Codex Prompt Polish")
    polishGui.SetFont("s10", "Microsoft YaHei UI")
    polishGui.MarginX := 14
    polishGui.MarginY := 12

    polishGui.AddText("x14 y10 w860", "选择会话和优化方式，然后生成结构化提示词。")
    polishGui.AddText("x14 y42 w60", "会话")
    APP.threadCombo := polishGui.AddComboBox("x78 y38 w650 ReadOnly")
    APP.threadCombo.OnEvent("Change", OnThreadChanged)
    refreshButton := polishGui.AddButton("x742 y37 w130 h26", "刷新会话")
    refreshButton.OnEvent("Click", OnRefreshThreads)
    APP.threadInfo := polishGui.AddText("x14 y70 w860 h38 +Wrap", "正在读取 Codex 会话……")

    polishGui.AddGroupBox("x14 y112 w858 h112", "优化设置")
    polishGui.AddText("x28 y142 w70", "提示词类型")
    APP.modeCombo := polishGui.AddDropDownList("x102 y138 w150 ReadOnly", [
        "系统提示词",
        "用户提示词",
        "迭代提示词"
    ])
    APP.modeCombo.Choose(2)
    APP.modeCombo.OnEvent("Change", OnModeChanged)

    polishGui.AddText("x270 y142 w100", "模板")
    APP.templateCombo := polishGui.AddDropDownList("x338 y138 w250 ReadOnly")
    APP.templateCombo.OnEvent("Change", OnTemplateChanged)

    polishGui.AddText("x610 y142 w60", "优化程度")
    APP.levelCombo := polishGui.AddDropDownList("x680 y138 w160 ReadOnly", [
        "轻量",
        "标准",
        "深入"
    ])
    APP.levelCombo.Choose(2)

    clipboardButton := polishGui.AddButton("x28 y180 w130 h27", "载入剪贴板")
    clipboardButton.OnEvent("Click", OnLoadClipboard)
    polishGui.AddText("x174 y185 w670", "草稿从剪贴板载入；上下文自动参考最近几条 user/assistant 消息。")

    APP.targetLabel := polishGui.AddText("x14 y240 w860", "待优化提示词")
    APP.targetEdit := polishGui.AddEdit(
        "x14 y262 w860 h260 +Multi +WantReturn +VScroll",
        ""
    )

    APP.previousLabel := polishGui.AddText("x14 y240 w860", "上一版提示词")
    APP.previousEdit := polishGui.AddEdit(
        "x14 y262 w860 h120 +Multi +WantReturn +VScroll",
        ""
    )
    APP.feedbackLabel := polishGui.AddText("x14 y394 w860", "本次改进要求")
    APP.feedbackEdit := polishGui.AddEdit(
        "x14 y416 w860 h104 +Multi +WantReturn +VScroll",
        ""
    )

    APP.resultLabel := polishGui.AddText("x14 y540 w860", "润色结果")
    APP.resultEdit := polishGui.AddEdit(
        "x14 y562 w860 h170 +Multi +VScroll +ReadOnly",
        ""
    )
    APP.statusText := polishGui.AddText("x14 y744 w860 h32 +Wrap", "就绪")
    APP.generateButton := polishGui.AddButton("x14 y784 w180 h34", "生成提示词")
    APP.generateButton.OnEvent("Click", OnGenerate)
    APP.copyButton := polishGui.AddButton("x204 y784 w130 h34", "复制结果")
    APP.copyButton.OnEvent("Click", OnCopyResult)
    APP.pasteButton := polishGui.AddButton("x344 y784 w170 h34", "粘贴到 ChatGPT")
    APP.pasteButton.OnEvent("Click", OnPasteResult)
    APP.iterateButton := polishGui.AddButton("x524 y784 w170 h34", "用结果继续迭代")
    APP.iterateButton.OnEvent("Click", OnIterateResult)
    settingsButton := polishGui.AddButton("x704 y784 w80 h34", "设置")
    settingsButton.OnEvent("Click", OnOpenSettings)
    closeButton := polishGui.AddButton("x794 y784 w80 h34", "关闭")
    closeButton.OnEvent("Click", OnGuiClose)

    polishGui.OnEvent("Close", OnGuiClose)
    APP.gui := polishGui
    PopulateTemplates("user")
    UpdateModeVisibility()
}

RefreshThreads() {
    global APP
    if !APP.gui
        return false

    ApplyStatus("正在读取 Codex 会话……")
    APP.generateButton.Enabled := false
    stdoutPath := TempFilePath("codex-threads", "tsv")
    stderrPath := TempFilePath("codex-threads-error", "txt")
    try {
        command := QuoteArg(APP.nodeExe)
            . " " QuoteArg(APP.paths["probe"])
            . " list --limit 30 --tsv"
        exitCode := RunCommandWait(command, stdoutPath, stderrPath)
        if (exitCode != 0) {
            detail := FileExist(stderrPath) ? Trim(FileRead(stderrPath, "UTF-8")) : ""
            throw Error(detail != "" ? detail : "probe.mjs 读取会话失败，退出码 " exitCode)
        }
        APP.threads := ParseThreadTsv(FileRead(stdoutPath, "UTF-8"))
        if (APP.threads.Length = 0)
            throw Error("没有找到可用的普通 Codex 会话。")

        labels := []
        for thread in APP.threads
            labels.Push(thread.name "  [" SubStr(thread.id, 1, 8) "]")
        APP.threadCombo.Delete()
        APP.threadCombo.Add(labels)
        APP.threadCombo.Choose(1)
        UpdateThreadInfo()
        APP.generateButton.Enabled := true
        ApplyStatus("已载入 " APP.threads.Length " 个会话，默认选择最新会话。")
        return true
    } catch Error as err {
        APP.threads := []
        APP.threadCombo.Delete()
        APP.threadInfo.Value := "读取会话失败"
        ApplyStatus("错误：" err.Message)
        LogError("RefreshThreads", err)
        return false
    } finally {
        CleanupFile(stdoutPath)
        CleanupFile(stderrPath)
    }
}

OnRefreshThreads(*) {
    RefreshThreads()
}

OnThreadChanged(*) {
    UpdateThreadInfo()
}

UpdateThreadInfo() {
    global APP
    thread := GetSelectedThread()
    if !thread {
        APP.threadInfo.Value := ""
        return
    }
    APP.threadInfo.Value := "ID: " thread.id "`n目录: " thread.cwd
}

GetSelectedThread() {
    global APP
    index := APP.threadCombo.Value
    if (index < 1 || index > APP.threads.Length)
        return ""
    return APP.threads[index]
}

OnModeChanged(*) {
    mode := GetModeId(APP.modeCombo.Text)
    PopulateTemplates(mode)
    UpdateModeVisibility()
}

OnTemplateChanged(*) {
    ApplyStatus("已选择：" APP.templateCombo.Text)
}

PopulateTemplates(mode) {
    global APP
    templates := GetModeTemplates(mode)
    labels := []
    defaultIndex := 1
    defaultId := GetDefaultTemplateId(mode)
    for index, template in templates {
        labels.Push(template.label)
        if (template.id = defaultId)
            defaultIndex := index
    }
    APP.templateCombo.Delete()
    APP.templateCombo.Add(labels)
    APP.templateCombo.Choose(defaultIndex)
}

GetSelectedTemplateId() {
    mode := GetModeId(APP.modeCombo.Text)
    templates := GetModeTemplates(mode)
    index := APP.templateCombo.Value
    if (index < 1 || index > templates.Length)
        throw Error("请选择优化模板。")
    return templates[index].id
}

UpdateModeVisibility() {
    global APP
    isIterate := (GetModeId(APP.modeCombo.Text) = "iterate")
    APP.targetLabel.Visible := !isIterate
    APP.targetEdit.Visible := !isIterate
    APP.previousLabel.Visible := isIterate
    APP.previousEdit.Visible := isIterate
    APP.feedbackLabel.Visible := isIterate
    APP.feedbackEdit.Visible := isIterate
    if isIterate
        ApplyStatus("迭代模式：填写上一版提示词和本次改进要求。")
}

OnLoadClipboard(*) {
    global APP
    clipboardText := Trim(A_Clipboard)
    if (clipboardText = "") {
        ApplyStatus("剪贴板为空。")
        return
    }
    if (StrLen(clipboardText) > APP.config.maxInputChars) {
        ApplyStatus("错误：剪贴板文本超过输入字符上限 " APP.config.maxInputChars "。")
        return
    }
    if (GetModeId(APP.modeCombo.Text) = "iterate")
        APP.previousEdit.Value := clipboardText
    else
        APP.targetEdit.Value := clipboardText
    ApplyStatus("已载入剪贴板文本作为草稿。")
}

OnGenerate(*) {
    global APP
    if APP.pending {
        ApplyStatus("已有请求正在执行，请稍候。")
        return
    }
    if EnvGet("DEEPSEEK_API_KEY") = "" {
        ApplyStatus("错误：环境变量 DEEPSEEK_API_KEY 未设置。")
        return
    }

    thread := GetSelectedThread()
    if !thread {
        ApplyStatus("请先选择会话。")
        return
    }

    try {
        mode := GetModeId(APP.modeCombo.Text)
        templateId := GetSelectedTemplateId()
        level := GetLevelId(APP.levelCombo.Text)
        targetPrompt := (mode = "iterate") ? "" : APP.targetEdit.Value
        previousPrompt := (mode = "iterate") ? APP.previousEdit.Value : ""
        iterateInput := (mode = "iterate") ? APP.feedbackEdit.Value : ""

        if (mode != "iterate" && Trim(targetPrompt) = "")
            throw Error("请输入待优化提示词，或点击“载入剪贴板”。")
        if (mode = "iterate" && Trim(previousPrompt) = "")
            throw Error("迭代模式需要上一版提示词。")
        if (mode = "iterate" && Trim(iterateInput) = "")
            throw Error("迭代模式需要本次改进要求。")
        inputChars := mode = "iterate"
            ? StrLen(previousPrompt) + StrLen(iterateInput)
            : StrLen(targetPrompt)
        if (inputChars > APP.config.maxInputChars)
            throw Error("输入超过字符上限：" inputChars "/" APP.config.maxInputChars)

        requestPath := TempFilePath("codex-polish-request", "json")
        outputPath := TempFilePath("codex-polish-result", "txt")
        errorPath := TempFilePath("codex-polish-error", "txt")
        requestJson := BuildRequestJson(
            thread.id,
            6,
            mode,
            templateId,
            level,
            targetPrompt,
            previousPrompt,
            iterateInput,
            APP.config
        )
        WriteUtf8File(requestPath, requestJson)

        command := QuoteArg(APP.nodeExe)
            . " " QuoteArg(APP.paths["worker"])
            . " generate"
            . " --request " QuoteArg(requestPath)
            . " --output " QuoteArg(outputPath)
            . " --error-output " QuoteArg(errorPath)
        pid := StartHiddenProcess(command)
        APP.pending := {
            pid: pid,
            requestPath: requestPath,
            outputPath: outputPath,
            errorPath: errorPath,
            timer: CheckGenerateWorker.Bind(pid)
        }
        APP.generateButton.Enabled := false
        APP.copyButton.Enabled := false
        APP.pasteButton.Enabled := false
        ApplyStatus("正在调用 DeepSeek……")
        SetTimer(APP.pending.timer, 250)
    } catch Error as err {
        ApplyStatus("错误：" err.Message)
        LogError("OnGenerate", err)
    }
}

CheckGenerateWorker(pid) {
    global APP
    if ProcessExist(pid) {
        if APP.pending
            SetTimer(APP.pending.timer, -250)
        return
    }
    pending := APP.pending
    if pending
        SetTimer(pending.timer, 0)
    APP.pending := ""
    APP.generateButton.Enabled := true
    try {
        errorText := (pending && FileExist(pending.errorPath))
            ? Trim(FileRead(pending.errorPath, "UTF-8"))
            : ""
        if (errorText != "")
            throw Error(errorText)
        if !pending || !FileExist(pending.outputPath)
            throw Error("DeepSeek worker 未生成结果文件。")

        APP.lastResult := FileRead(pending.outputPath, "UTF-8")
        APP.resultEdit.Value := APP.lastResult
        APP.copyButton.Enabled := true
        APP.pasteButton.Enabled := true
        ApplyStatus("生成完成。")
    } catch Error as err {
        ApplyStatus("错误：" err.Message)
        LogError("CheckGenerateWorker", err)
        APP.copyButton.Enabled := APP.lastResult != ""
        APP.pasteButton.Enabled := APP.lastResult != ""
    } finally {
        if pending {
            CleanupFile(pending.requestPath)
            CleanupFile(pending.outputPath)
            CleanupFile(pending.errorPath)
        }
    }
}

OnCopyResult(*) {
    global APP
    if (APP.lastResult = "") {
        ApplyStatus("当前没有可复制的结果。")
        return
    }
    A_Clipboard := APP.lastResult
    ApplyStatus("结果已复制到剪贴板。")
}

OnPasteResult(*) {
    global APP
    if (APP.lastResult = "") {
        ApplyStatus("当前没有可粘贴的结果。")
        return
    }
    if !APP.chatGptHwnd {
        ApplyStatus("找不到原 ChatGPT 窗口，请使用“复制结果”。")
        return
    }

    savedClipboard := A_Clipboard
    A_Clipboard := APP.lastResult
    try {
        WinActivate("ahk_id " APP.chatGptHwnd)
        if !WinWaitActive("ahk_id " APP.chatGptHwnd, , 3)
            throw Error("无法重新激活 ChatGPT 窗口。")
        Sleep(150)
        Send("^v")
        Sleep(200)
        ApplyStatus("结果已粘贴到 ChatGPT 当前焦点位置，未自动发送。")
    } catch Error as err {
        ApplyStatus("错误：" err.Message)
        LogError("OnPasteResult", err)
    } finally {
        A_Clipboard := savedClipboard
    }
}

OnIterateResult(*) {
    global APP
    if (APP.lastResult = "") {
        ApplyStatus("当前没有可用于迭代的结果。")
        return
    }
    APP.modeCombo.Choose(3)
    PopulateTemplates("iterate")
    UpdateModeVisibility()
    APP.previousEdit.Value := APP.lastResult
    APP.feedbackEdit.Focus()
    ApplyStatus("已切换到迭代模式，请填写本次改进要求。")
}

OnOpenSettings(*) {
    global APP
    if !APP.settingsGui
        BuildSettingsGui()
    APP.settingsModel.Value := APP.config.model
    APP.settingsBaseUrl.Value := APP.config.baseUrl
    APP.settingsThinking.Value := APP.config.thinkingMode
    APP.settingsTemperature.Value := APP.config.temperature
    APP.settingsMaxInput.Value := APP.config.maxInputChars
    APP.settingsMaxOutput.Value := APP.config.maxOutputTokens
    APP.settingsTimeout.Value := APP.config.timeoutMs
    APP.settingsContextAware.Value := APP.config.contextAware
    APP.settingsContextMessages.Value := APP.config.contextMaxMessages
    APP.settingsContextChars.Value := APP.config.contextMaxChars
    APP.settingsStatus.Value := "配置保存到 " APP.configPath
    APP.settingsGui.Show("w640 h560")
}

BuildSettingsGui() {
    global APP
    settingsGui := Gui("+AlwaysOnTop", "提示词增强设置")
    settingsGui.SetFont("s10", "Microsoft YaHei UI")
    settingsGui.MarginX := 14
    settingsGui.MarginY := 12

    settingsGui.AddGroupBox("x14 y12 w612 h178", "DeepSeek")
    settingsGui.AddText("x28 y42 w90", "模型")
    APP.settingsModel := settingsGui.AddEdit("x120 y38 w490", "")
    settingsGui.AddText("x28 y77 w90", "Base URL")
    APP.settingsBaseUrl := settingsGui.AddEdit("x120 y73 w490", "")
    APP.settingsThinking := settingsGui.AddCheckBox("x120 y108 w300", "启用思考模式")
    settingsGui.AddText("x28 y143 w90", "温度")
    APP.settingsTemperature := settingsGui.AddEdit("x120 y139 w100", "")
    settingsGui.AddText("x235 y143 w360", "0–1；思考模式下 API 会忽略温度")

    settingsGui.AddGroupBox("x14 y200 w612 h108", "限制")
    settingsGui.AddText("x28 y230 w110", "输入字符上限")
    APP.settingsMaxInput := settingsGui.AddEdit("x145 y226 w120", "")
    settingsGui.AddText("x285 y230 w100", "输出 token 上限")
    APP.settingsMaxOutput := settingsGui.AddEdit("x395 y226 w120", "")
    settingsGui.AddText("x28 y265 w110", "超时（毫秒）")
    APP.settingsTimeout := settingsGui.AddEdit("x145 y261 w120", "")

    settingsGui.AddGroupBox("x14 y318 w612 h142", "对话上下文")
    APP.settingsContextAware := settingsGui.AddCheckBox("x28 y345 w220", "启用上下文感知")
    settingsGui.AddText("x28 y380 w130", "最多消息条数")
    APP.settingsContextMessages := settingsGui.AddEdit("x165 y376 w100", "")
    settingsGui.AddText("x300 y380 w100", "字符预算")
    APP.settingsContextChars := settingsGui.AddEdit("x405 y376 w100", "")
    settingsGui.AddText("x28 y415 w560", "从最新消息向前取；0 表示禁用对应预算。")

    APP.settingsStatus := settingsGui.AddText("x14 y470 w612 h32 +Wrap", "")
    saveButton := settingsGui.AddButton("x450 y510 w100 h30", "保存")
    saveButton.OnEvent("Click", OnSaveSettings)
    cancelButton := settingsGui.AddButton("x560 y510 w66 h30", "取消")
    cancelButton.OnEvent("Click", OnSettingsClose)
    settingsGui.OnEvent("Close", OnSettingsClose)
    APP.settingsGui := settingsGui
}

OnSaveSettings(*) {
    global APP
    try {
        candidate := {
            model: APP.settingsModel.Value,
            baseUrl: APP.settingsBaseUrl.Value,
            thinkingMode: APP.settingsThinking.Value,
            temperature: APP.settingsTemperature.Value,
            maxInputChars: APP.settingsMaxInput.Value,
            maxOutputTokens: APP.settingsMaxOutput.Value,
            timeoutMs: APP.settingsTimeout.Value,
            contextAware: APP.settingsContextAware.Value,
            contextMaxMessages: APP.settingsContextMessages.Value,
            contextMaxChars: APP.settingsContextChars.Value
        }
        APP.config := SavePolisherConfig(APP.configPath, candidate)
        APP.settingsStatus.Value := "已保存。"
        ApplyStatus("设置已保存到本地 INI。")
    } catch Error as err {
        APP.settingsStatus.Value := "错误：" err.Message
        LogError("OnSaveSettings", err)
    }
}

OnSettingsClose(*) {
    global APP
    if APP.settingsGui
        APP.settingsGui.Hide()
}

OnGuiClose(*) {
    global APP
    APP.gui.Hide()
}

OnAppExit(*) {
    global APP
    if APP.pending && !ProcessExist(APP.pending.pid) {
        CleanupFile(APP.pending.requestPath)
        CleanupFile(APP.pending.outputPath)
        CleanupFile(APP.pending.errorPath)
    }
}

ApplyStatus(message) {
    global APP
    if APP.statusText
        APP.statusText.Value := message
}

WriteUtf8File(path, text) {
    file := FileOpen(path, "w", "UTF-8")
    if !file
        throw Error("无法写入文件：" path)
    try file.Write(text)
    finally file.Close()
}

CleanupFile(path) {
    try FileDelete(path)
}

LogError(context, err) {
    logPath := GetPromptPolisherToolDir() "\CodexPromptPolisher_error.log"
    line := FormatTime(A_Now, "yyyy-MM-dd HH:mm:ss")
        . " [" context "] "
        . (IsObject(err) ? err.Message " (line " err.Line ")" : String(err))
        . "`n"
    try FileAppend(line, logPath, "UTF-8")
}
#HotIf WinActive("ahk_exe ChatGPT.exe")
!a:: OpenPromptPolish()
#HotIf