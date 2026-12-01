#HotIf WinActive("ahk_exe modIfyword1.exe") or WinActive("ahk_exe modIfyword2.exe")
!z:: Send "{Down}"
!x:: Send "{UP}"
#HotIf WinActive("数据 ahk_class TkTopLevel ahk_exe 文本校正.exe")
    or WinActive("ahk_exe modIfyword1.exe") or WinActive("ahk_exe modIfyword2.exe")
Numpad1:: Send("１")
Numpad2:: Send("２")
Numpad3:: Send("３")
Numpad4:: Send("４")
Numpad5:: Send("５")
Numpad6:: Send("６")
Numpad7:: Send("７")
Numpad8:: Send("８")
Numpad9:: Send("９")
Numpad0:: Send("０")
NumpadDot:: Send "{Text}．"
#HotIf WinActive("等待列表 ahk_exe 文本校正.exe")
XButton2:: MyClick("Button2")
#HotIf WinActive("ahk_class TkTopLevel ahk_exe 文本校正.exe", , "原图")
XButton2:: Pause -1  ; Pause/Break 键.
;^w:: {
;Title := WinGetTitle("A")
;Run(Title)
;}
WheelUp::
{
    Send("{F1}")
    if (A_IsPaused) {
        Sleep(0)
        if WinWaitActive("原图 ahk_exe 文本校正.exe", , 1) {
            Sleep(100)
            WinActivate("数据 ahk_exe 文本校正.exe")
            Sleep(200)
            Click
        }
    }
}
WheelDown::
{
    Send("{F2}")
    if (A_IsPaused) {
        Sleep(0)
        if WinWaitActive("原图 ahk_exe 文本校正.exe", , 1) {
            Sleep(100)
            WinActivate("数据 ahk_exe 文本校正.exe")
            Sleep(200)
            Click
            if WinExist("等待列表")
                WinActivate
        }
    }
}
; #HotIf WinActive("ahk_class TkTopLevel ahk_exe 文本校正.exe")
:*:qq:: {
    SendSymbol("．")
}
:*:ww:: {
    SendSymbol("－")
}
:*:ee:: {
    SendSymbol("、")
}
:*:aa:: {
    SendSymbol("，")
}
:*:ss:: {
    SendSymbol("入")
}
:*:rr:: {
    SendSymbol("——")
}
:*:ff:: {
    SendSymbol("—")
}
RButton::
:*:dd::
{
    Critical()
    MouseGetPos(, , &OutputVarWin, &OutputVarControl)
    If !InStr(OutputVarControl, "Button") {
        Click "Right"
        return
    }
    Click()
    MouseGetPos(&mx, &my)
    Sleep(-1)
    Click("802, 85")
    Sleep(-1)
    Click(mx, my, 0)
    Sleep(20)
}
!1:: SendSymbol("Ⅰ")
!2:: SendSymbol("Ⅱ")
!3:: SendSymbol("Ⅲ")
!4:: SendSymbol("Ⅳ")
!5:: SendSymbol("Ⅴ")
!6:: SendSymbol("Ⅵ")
!7:: SendSymbol("Ⅶ")
!8:: SendSymbol("Ⅷ")
!9:: SendSymbol("Ⅸ")
!0:: SendSymbol("Ⅹ")
!q:: SendSymbol("α")
!w:: SendSymbol("β")
!e:: SendSymbol("γ")
!x:: SendSymbol("１/１６")
!z:: {
    Click
    Sleep 250
    A_Clipboard := "·"
    Sleep 50
    Send "^v"
    Sleep 200
    Send("{Enter}")
}
SendSymbol(symbol)
{
    KeyWait "alt"
    Click()
    Sleep(200)
    ; Send("^a")
    SendText(symbol)
    Sleep(100)
    Send("{Enter}")
}
