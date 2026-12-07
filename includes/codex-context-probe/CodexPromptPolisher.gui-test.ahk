#Requires AutoHotkey v2.0
#ErrorStdOut "UTF-8"

#Include CodexPromptPolisher.ahk

try {
    EnsureCodexPromptPolisherInitialized()
    BuildGui()
    BuildSettingsGui()
    if !RefreshThreads()
        throw Error("RefreshThreads failed")
    APP.gui.Show("Hide")
    APP.gui.Destroy()
    ExitApp(0)
} catch Error as err {
    FileAppend("GUI integration test failed: " err.Message " (line " err.Line ")`n", "**")
    ExitApp(1)
}
