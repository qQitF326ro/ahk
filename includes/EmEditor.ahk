#HotIf WinActive("ahk_class EmEditorMainFrame3")
!1:: {
    Send("!fm")
    Sleep 20
    If WinWaitActive("重命名并保存 ahk_class #32770", , 2) {
        ControlChooseString("UTF-8 无签名", "ComboBox4")
        PostMessage(0x00F5, 0, 0, "Button2")
        If WinWaitActive("确认另存为 ahk_class #32770", , 2) {
            PostMessage(0x00F5, 0, 0, "是")
        }
    }
}
!2:: {
    Send("!fm")
    Sleep 20
    If WinWaitActive("重命名并保存 ahk_class #32770", , 2) {
        ControlChooseString("系统默认", "ComboBox4")
        PostMessage(0x00F5, 0, 0, "Button2")
        If WinWaitActive("确认另存为 ahk_class #32770", , 2) {
            PostMessage(0x00F5, 0, 0, "是")
        }
    }
}
~CapsLock & WheelUp:: Send("^+{F6}")
~CapsLock & WheelDown:: Send("^{F6}")
XButton2:: Send("+{Home}")
+XButton2:: Send("{Backspace}")
Esc:: {
    Send("^s")
    Sleep(50)
    Send("^w")
    WinMinimize
}

; ============================================================
; Alt+Z：复制 https 链接后在当前行打书签，再切到 Chrome 地址栏打开
; 流程：清空剪贴板 → 等待新内容（最长 1 秒）→ 仅处理 https 开头的文本
;       → EmEditor 当前行书签（Ctrl+F2）→ Chrome 地址栏粘贴并回车
; ============================================================
!z:: {
    ; 1. 清空剪贴板
    Click
    A_Clipboard := ""
    Send "^c"
    ; 2. 等待剪贴板出现新内容，最长 1 秒
    if !ClipWait(1) {
        return
    }

    ; 3. 内容以 https 开头（不区分大小写）才继续
    try {
        copiedText := A_Clipboard
    } catch {
        return
    }
    if !RegExMatch(copiedText, "i)^https") {
        return
    }

    ; 4. 当前行设置/取消书签
    Send "^{F2}"

    ; 5. 激活 Chrome，切到地址栏并打开链接
    Title := "ahk_group browser"
    if WinExist(Title) {
        WinActivate(Title)
        if WinWaitActive(Title, , 2) {
            Sleep 100
            Send "^l"
            Sleep 100
            Send "^v"
            Sleep 150
            Send "{enter}"
        }
    }
}
