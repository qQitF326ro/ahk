#HotIf WinActive("Everything ahk_exe Everything.exe")
!q:: {
    Control := "Edit1"
    SendString := " distinct-sort:name;date-modified distinct:name"
    ControlFocus(Control)
    Sleep(10)
    Text := ControlGetText(Control)
    If !InStr(Text, SendString) {
        ControlSend "{End}", Control
        Sleep(40)
        EditPaste SendString, Control
    }
}
Capslock:: Openimges(0)
Openimges(Clickmode := 0) {
    global psExe
    if (Clickmode) {
        Click()
    }
    A_Clipboard := ""
    Sleep(10)
    Send("^c")
    Sleep(100)
    if !ClipWait(1)
        return
    filePaths := A_Clipboard
    filePaths := StrReplace(filePaths, "`r`n", A_Space)
    filePaths := StrReplace(filePaths, "`n", A_Space)
    Run_AsUser(psExe, filePaths)
    Sleep(100)
    if WinWaitActive("ahk_class Photoshop", , 2) {
        Sleep(200)
        Send("^1")
    }
}

#HotIf WinActive("Everything ahk_exe Everything.exe") and IsEverythingEdit1()
^v:: {
    txt := A_Clipboard
    ; 去掉结尾的一个 CRLF
    txt := RegExReplace(txt, "^\r\n")
    txt := RegExReplace(txt, "\r\n$")
    ; 把中间剩余的 CRLF 替换为 |
    txt := StrReplace(txt, "`r`n", "|")
    Send "{End}"
    EditPaste txt, "Edit1"
}
IsEverythingEdit1() {
    fcontrol := ControlGetClassNN(ControlGetFocus("A"))
    if (fcontrol = "Edit1")
        return true
    else
        return false
}
#HotIf WinActive("WPS 表格 ahk_class XLMAIN") || WinActive("EmEditor ahk_class EmEditorMainFrame3")
!q:: {
    ; 1. 清空剪贴板并获取选中文本
    A_Clipboard := ""
    Sleep(20)
    Send("^c")
    if !ClipWait(1) {
        return
    }
    copiedText := Trim(A_Clipboard, " `t`r`n")
    if (copiedText = "") {
        return
    }
    ; 2. 检测 Everything 窗口是否存在，不存在则启动
    evWinTitle := "Everything ahk_class EVERYTHING_(1.5a)"
    if !WinExist(evWinTitle) {
        Run(EverythingPath)
        if !WinWait(evWinTitle, "", 2) {
            return
        }
    }
    ; 3. 获取并解析当前 Edit1 的搜索文本
    currentSearch := ControlGetText("Edit1", evWinTitle)
    
    ; 正则匹配：提取末尾最后一个反斜杠（包含其后的空格）之前的所有路径部分
    if RegExMatch(currentSearch, "^(.*\\)\s*([^\\]*)$", &match) {
        basePath := match[1]
        newSearch := basePath := RegExReplace(basePath, "\s+$") . " " . copiedText
    } else {
        newSearch := copiedText
    }
    ; 4. 更新控件内容并激活窗口
    ControlSetText(newSearch, "Edit1", evWinTitle)
    WinActivate(evWinTitle)
    ControlFocus("Edit1", evWinTitle)
    Send("{Enter}")
}
