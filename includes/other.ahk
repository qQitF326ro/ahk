#HotIf isBlockPageDown
PgDn:: return
#HotIf WinActive("ahk_group savebox1")   ; 各种保存窗口类型1（注意不是另存为窗口）
x:: Send "n"
f:: Send "{esc}"
s:: Send "y"
#HotIf WinActive("远程桌面连接 ahk_class TscShellContainerClass")
!a:: Send "Administrator"
#HotIf !WinActive("ahk_class TscShellContainerClass")
XButton1:: Send("{Enter}")
XButton2:: Send("{Delete}")
#HotIf WinActive("ahk_class CASCADIA_HOSTING_WINDOW_CLASS")
!q:: Send("^+t")
!WheelUp:: Send("^+{Tab}")
!WheelDown:: Send("^{Tab}")
#HotIf WinActive("ahk_exe Umi-OCR.exe")
F1:: Send("{F24}")
Space:: Fallback_OCR(0)
#HotIf WinActive("ahk_group EscClose")
Esc:: {
    WinClose "A"
    If WinWaitActive("ahk_group WaitClose", , 2) {
        Sleep 50
        PostMessage(0x00F5, 0, 0, "Button1")
    }
}

#HotIf WinActive("ahk_class SkinDialog")
Esc:: {
    activeTitle := WinGetTitle("A")
    if (activeTitle = "")
        WinClose("A")
}
#HotIf WinActive("ahk_class Qt51514QWindowIcon")
!q:: Send("{Text}收到")
#HotIf WinActive("图像批量处理工具 ahk_class TkTopLevel")
w:: {
    WinMove(30, 0) ; 1400, 950
}
a:: {
MyClick("TkChild16")
Sleep(20)
Send "^a"
Sleep(20)
Send "{delete}"
Sleep(30)
Sendtext A_Clipboard
MyClick("Button2")
}
#HotIf WinActive("目录批量重命名工具 ahk_exe 文件夹改名.exe")
a:: {
    WinMove(, , 800, 750, "目录批量重命名工具")
    MyClick("TkChild16")
    Sleep(100)
    Send("^a")
    Send("{text}D:/7103/BJ6021图像处理所需程序/0-文件夹改名/对应表.csv")
}
d:: {
    MyClick("TkChild5")
    Sleep(100)
    MyClick("TkChild4")
}
#HotIf WinActive("FileZilla ahk_class wxWindowNR")
MButton:: Send("{F5}")
#HotIf !WinActive("ahk_group ShiftCustomActionAllowed")
; 监控左 Shift 抬起
~LShift Up:: {
    ; A_PriorKey 记录的是上一次按下的键
    ; 如果抬起 Shift 时，上一个按下的键就是 LShift 自己，说明中间没有按其他键
    if (A_PriorKey = "LShift") {
        ToggleSogouIME()
    }
}
~RShift Up:: {
    ; A_PriorKey 记录的是上一次按下的键
    ; 如果抬起 Shift 时，上一个按下的键就是 LShift 自己，说明中间没有按其他键
    if (A_PriorKey = "RShift") {
        ToggleSogouIME()
    }
}
#HotIf ; 关闭上下文敏感
; 切换输入法状态
ToggleSogouIME() {
    try {
        hwnd := WinActive("A")
        if !hwnd
            return
        imeWnd := DllCall("imm32\ImmGetDefaultIMEWnd", "UInt", hwnd)
        if !imeWnd
            return
        ; 检测当前状态
        imeStatus := DllCall("SendMessage", "UInt", imeWnd, "UInt", 0x283, "UInt", 0x005, "UInt", 0)
        ; 切换状态 (如果开则关，如果关则开)
        newMode := !imeStatus
        DllCall("SendMessage", "UInt", imeWnd, "UInt", 0x283, "UInt", 0x006, "UInt", newMode)
    }
}
#HotIf WinActive("ahk_group CapsLockActive")
CapsLock:: {
    if (A_ThisHotkey = "CapsLock") {
        StartTime := A_TickCount
        KeyWait("CapsLock")
        holdTime := A_TickCount - StartTime
        if (holdTime > 400) {
            SetCapsLockState(!GetKeyState("CapsLock", "T"))
        } else {
            Send("^+f")
        }
    }
}

#HotIf