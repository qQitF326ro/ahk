#HotIf WinActive("复杂画框1. 9. 4 ahk_exe box06_f.exe")
q:: Send "!b"
!WheelUp:: Send("{F6}")
!WheelDown:: Send("{F5}")
#HotIf WinActive("复杂画框1. 8. 1 ahk_exe box06_f.exe")
~a:: SplitArticle(1)
d:: SplitArticle(2)
e:: SplitArticle(0)
q:: SplitArticle(3)
~w:: SplitArticle(4)
SplitArticle(mode := 0) {
    BlockInput 0
    If (mode = 1 || mode = 2 || mode = 3) {
        Click
    }
    If (mode = 0) {
        toolbarHwnd := ControlGetHwnd("ToolbarWindow325", "复杂画框 ahk_exe box06_f.exe")
        TB_ISBUTTONCHECKED := 0x40A
        result := SendMessage(
            TB_ISBUTTONCHECKED,
            32873,
            0,
            ,
            "ahk_id " toolbarHwnd
        )
        if !result {
            PostMessage(0x111, 32873, 0, , "复杂画框 ahk_exe box06_f.exe")
            Sleep 100
        }
    }
    Send "^a"
    StartTime := A_TickCount
    Loop {
        If WinActive("文章编号") {
            Send "{Enter}"
            break
        }
        If WinActive("Box06", "请先选中需要编文章号的框！") {
            WinClose
            BlockInput 0
            Return
        }
        If (A_TickCount - StartTime > 2000) {
            BlockInput 0
            Return
        }
        Sleep 20
    }
    If (mode = 0) {
        Send "{t 3}"
        Sleep 100
        Send "{t 3}"
        toolbarHwnd := ControlGetHwnd("ToolbarWindow325", "复杂画框 ahk_exe box06_f.exe")
        TB_ISBUTTONCHECKED := 0x40A
        result := SendMessage(
            TB_ISBUTTONCHECKED,
            32873,
            0,
            ,
            "ahk_id " toolbarHwnd
        )
        if result {
            PostMessage(0x111, 32873, 0, , "复杂画框 ahk_exe box06_f.exe")
            Sleep 100
        }
        
    }
    If (mode = 1) {
        Click
        Send "!w"
    }
    If (mode = 2) {
        Click
        Send "{t 3}"
        Click
        Send "!g"
        Sleep 20
        Send "{t 3}"
    }
    If (mode = 3) {
        Click
        Sleep 20
        Send "{t 3}"
        Click
        Send "!w"
        Send "!d"
    }
    If (mode = 4) {
        Click
        Sleep 20
        Send "!w"
    }
    Sleep 10
    BlockInput 0
    Return
}
XButton1:: Send "i"
c:: Send "i"
v:: Send "i"
XButton2:: Send "{delete}"
CapsLock:: Send "{delete}"
#space:: Return
s:: {
    CoordMode "Mouse", "Window"
;    MouseGetPos &originalX, &originalY
;    Click "610, 65"
;    Sleep 150
;    MouseMove originalX, originalY
;    Sleep 50
    PostMessage(0x111, 32873, 0, , "复杂画框 ahk_exe box06_f.exe")

toolbarHwnd := ControlGetHwnd("ToolbarWindow325")
TB_ISBUTTONCHECKED := 0x40A
result := SendMessage(
    TB_ISBUTTONCHECKED,
    32873,
    0,
    ,
    "ahk_id " toolbarHwnd
)
ToolTip
if result
    ToolTip "关闭分广告模式"
else
    ToolTip "启用分广告模式"
SetTimer () => ToolTip(), -1500
;MsgBox result
    
}
g:: {
    try WinClose "质检信息 ahk_exe box06_f.exe"
    PostMessage(0x111, 32910, 0, , "复杂画框 ahk_exe box06_f.exe")
    Sleep 100
    PostMessage(0x111, 32899, 0, , "复杂画框 ahk_exe box06_f.exe")
;    CoordMode "Mouse", "Window"
;    If (A_ScreenWidth = 1440 && A_ScreenHeight = 900) {
;        Click "280, 85"
;        Sleep 100
;        Click "330, 85"
;    } else If (A_ScreenWidth = 1920 && A_ScreenHeight = 1080) {
;        Click "1490, 65"
;        Sleep 100
;        Click "1535, 65"
;    }
}
f:: {
    Send "^+a"
    Sleep 200
    Send "+a"
    Sleep 100
    Send "^+a"
}
z:: Send "^{LButton}"
x:: {
    BlockInput 1
    Send "{LButton}"
    Sleep 100
    Send "!{LButton}"
    BlockInput 0
}
~Lshift & WheelUp::  ; 向左滚动.
{
    Loop 6  ; <-- 增加这个值来加快滚动速度.
        try SendMessage 0x0114, 0, 0, ControlGetFocus("A")  ; 0x0114 是 WM_HSCROLL, 它后面的 0 是 SB_LINELEFT.
}
~Lshift & WheelDown::  ; 向右滚动.
{
    Loop 6  ; <-- 增加这个值来加快滚动速度.
        try SendMessage 0x0114, 1, 0, ControlGetFocus("A")  ; 0x0114 是 WM_HSCROLL, 它后面的 1 是 SB_LINERIGHT.
}
#HotIf WinActive("ahk_exe box06_f.exe")
F4:: {
    checkWindow := "质检信息 ahk_class #32770 ahk_exe box06_f.exe"
    If WinExist(checkWindow) {
        Sleep(10)
        Hwnd_Button3 := ControlGetHwnd("Button3")
        ControlSetChecked(1, Hwnd_Button3)
    } else {
        WinActivate "画框 ahk_exe box06_f.exe"
        Sleep(10)
        Send "{F3}"
        If WinWait(checkWindow, , 0.5) {
            Sleep(10)
            Hwnd_Button3 := ControlGetHwnd("Button3")
            ControlSetChecked(1, Hwnd_Button3)
        }
    }
    try WinClose checkWindow
    Sleep(20)
    WinActivate "画框 ahk_exe box06_f.exe"
}