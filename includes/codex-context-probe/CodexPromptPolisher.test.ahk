#Requires AutoHotkey v2.0
#ErrorStdOut "UTF-8"

#Include lib\CodexPromptPolisher.ahk

try {
    RunSelfTests()
} catch Error as err {
    FileAppend("AHK self-test failed: " err.Message "`n", "**")
    ExitApp(1)
}
ExitApp(0)

RunSelfTests() {
    AssertEqual(JsonEscape("a`"b\c`n"), "a\`"b\\c\n", "JSON escaping")

    parsed := ParseThreadTsv(
        "id-1`tThread One`t2026-12-05T01:00:00.000Z`tC:\Work`n"
        . "id-2`tThread Two`t2026-12-05T02:00:00.000Z`tD:\Other"
    )
    AssertEqual(parsed.Length, 2, "TSV thread count")
    AssertEqual(parsed[1].id, "id-1", "TSV first id")
    AssertEqual(parsed[2].cwd, "D:\Other", "TSV second cwd")

    AssertEqual(GetModeTemplates("system").Length, 4, "system template count")
    AssertEqual(GetModeTemplates("user").Length, 3, "user template count")
    AssertEqual(GetModeTemplates("iterate").Length, 2, "iterate template count")
    AssertEqual(GetDefaultTemplateId("user"), "user-prompt-professional", "user default")

    testConfig := GetDefaultPolisherConfig()
    testConfig.temperature := 0.4
    requestJson := BuildRequestJson(
        "thread-id",
        6,
        "user",
        "user-prompt-professional",
        "standard",
        "line 1`nline 2 `"quoted`"",
        "",
        "",
        testConfig
    )
    AssertEqual(
        InStr(requestJson, '"targetPrompt":"line 1\nline 2 \"quoted\""') > 0,
        true,
        "request target JSON"
    )
    AssertEqual(InStr(requestJson, "DEEPSEEK_API_KEY"), 0, "API key never serialized")
    controlJson := BuildRequestJson(
        "thread-id",
        6,
        "user",
        "user-prompt-basic",
        "light",
        "before" Chr(1) "after",
        "",
        "",
        testConfig
    )
    AssertEqual(InStr(controlJson, "\u0001") > 0, true, "control character escaped")
    AssertEqual(InStr(requestJson, '"temperature":0.4') > 0, true, "temperature serialized")
    AssertEqual(InStr(requestJson, '"maxOutputTokens":8192') > 0, true, "output tokens serialized")
    AssertEqual(InStr(requestJson, '"contextMaxChars":4000') > 0, true, "context chars serialized")
    AssertEqual(InStr(requestJson, '"thinkingMode":true') > 0, true, "thinking mode serialized")

    nodeExe := FindNodeExecutable()
    AssertEqual(FileExist(nodeExe) != "", true, "Node executable exists")
    toolPaths := GetToolPaths(A_ScriptDir)
    AssertEqual(FileExist(toolPaths["probe"]), "A", "probe.mjs exists")
    AssertEqual(FileExist(toolPaths["worker"]), "A", "deepseek-worker.mjs exists")
    AssertEqual(FileExist(toolPaths["catalog"]), "A", "prompt-catalog.json exists")
    pathCount := 0
    for key, path in toolPaths {
        pathCount += 1
        AssertEqual(path != "", true, "enumerable path " key)
    }
    AssertEqual(pathCount, 3, "tool path map count")

    stdoutPath := TempFilePath("ahk-command-test-out", "txt")
    stderrPath := TempFilePath("ahk-command-test-err", "txt")
    try {
        exitCode := RunCommandWait(
            QuoteArg(nodeExe) . ' --version',
            stdoutPath,
            stderrPath
        )
        AssertEqual(exitCode, 0, "Node --version exit code")
        AssertEqual(InStr(FileRead(stdoutPath, "UTF-8"), "v") > 0, true, "captured Node version")
        AssertEqual(FileRead(stderrPath, "UTF-8"), "", "empty Node stderr")
    } finally {
        CleanupFile(stdoutPath)
        CleanupFile(stderrPath)
    }

    pid := StartHiddenProcess(QuoteArg(nodeExe) . ' --version')
    AssertEqual(pid > 0, true, "background process returns pid")
    Loop 50 {
        if !ProcessExist(pid)
            break
        Sleep(50)
    }
    AssertEqual(ProcessExist(pid), 0, "background process exits")

    mainScript := FileRead(A_ScriptDir "\CodexPromptPolisher.ahk", "UTF-8")
    AssertEqual(
        RegExMatch(mainScript, "m)^[ \t]+global\s+APP\s*:="),
        0,
        "global APP must not be reset to a string"
    )
    AssertEqual(
        RegExMatch(mainScript, "m)^\s*gui\s*:=\s*Gui\("),
        0,
        "local variable must not shadow built-in Gui"
    )
    AssertEqual(
        RegExMatch(mainScript, "APP\.paths\.(probe|worker|catalog)"),
        0,
        "Map values must use bracket syntax"
    )

    configPath := TempFilePath("codex-polisher-config", "ini")
    try {
        config := LoadPolisherConfig(configPath)
        AssertEqual(config.temperature, 0.3, "default temperature")
        AssertEqual(config.maxInputChars, 12000, "default input chars")
        AssertEqual(config.maxOutputTokens, 8192, "default output tokens")
        AssertEqual(config.contextMaxMessages, 8, "default context messages")
        AssertEqual(config.contextMaxChars, 4000, "default context chars")
        AssertEqual(config.contextAware, true, "default context aware")
        AssertEqual(config.thinkingMode, true, "default thinking mode")
        AssertEqual(config.model, "deepseek-flash", "default model")

        config.temperature := 0.45
        config.maxInputChars := 9000
        config.contextAware := false
        SavePolisherConfig(configPath, config)
        reloaded := LoadPolisherConfig(configPath)
        AssertEqual(reloaded.temperature, 0.45, "saved temperature")
        AssertEqual(reloaded.maxInputChars, 9000, "saved input chars")
        AssertEqual(reloaded.contextAware, false, "saved context aware")
    } finally {
        CleanupFile(configPath)
    }
}

AssertEqual(actual, expected, message) {
    if (actual != expected)
        throw Error(message " (expected " String(expected) ", got " String(actual) ")")
}

CleanupFile(path) {
    try FileDelete(path)
}
