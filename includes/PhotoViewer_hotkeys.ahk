#HotIf WinActive("ahk_class RCImageViewerFrame")
f:: Openimges(0)
a:: Send("^l")
d:: Send("^r")
w:: Send("{Left}")
s:: Send("{Right}")
r:: {
    winState := WinGetMinMax("ahk_class RCImageViewerFrame")
    if (winState = 1)  ; 1 = 最大化，0 = 正常，-1 = 最小化
    {
        WinRestore("ahk_class RCImageViewerFrame")
    }
    WinMove(0, 97, 994, 900, "ahk_class RCImageViewerFrame")
    return
}
#HotIf WinActive("ACDSee")
    && ActiveWinClassContains("Afx:00400000:b:00010003:00000006")
; WheelUp::Send {NumpadAdd}
; WheelDown::Send {NumpadSub}
w:: Send("{PgUp}")
s:: Send("{PgDn}")
Space:: {
    Send("^!{Right}")
    Sleep(300)
    Send("^!{Right}")
    Sleep(370)
    ControlSend "{Enter}"
}
a:: {
    Send("^!{Left}")
    if WinWait("正在应用旋转 ahk_class #32770", , 1) {
    If !WinWaitClose("正在应用旋转 ahk_class #32770") {
        Sleep(300)
    }
    Sleep(20)
    ControlSend "{Enter}", , "ACDSee"
    }
}
d:: {
    Send("^!{Right}")
    if WinWait("正在应用旋转 ahk_class #32770", , 1) {
    If !WinWaitClose("正在应用旋转 ahk_class #32770") {
        Sleep(300)
    }
    Sleep(20)
    ControlSend "{Enter}", , "ACDSee"
    }
}
#HotIf WinActive("ACDSee")
    ; && ActiveWinClassContains("Afx:00400000:0:00000000:00900015:")
f:: Openimges(1)
Capslock:: Openimges(0)
Esc:: return
!w:: return

#HotIf WinActive("ahk_class Photo_Lightweight_Viewer")
a:: PostMessage(0x00F5, 0, 0, "Photos_ButtonEx15")
d:: PostMessage(0x00F5, 0, 0, "Photos_ButtonEx16")
w:: PostMessage(0x00F5, 0, 0, "Photos_ButtonEx12")
s:: PostMessage(0x00F5, 0, 0, "Photos_ButtonEx14")
Space:: {
    loop 2 {
        Sleep(90)
        PostMessage(0x00F5, 0, 0, "Photos_ButtonEx15")
    }
}



;#HotIf WinActive("2345看图王 ahk_class RCImageViewerFrame")
;a::
;{
;    global InputDate
;    ib := InputBox("请输入8位日期，例如 20120506", "输入日期", , InputDate)
;    if (ib.Result != "OK")
;        return
;    if !RegExMatch(ib.Value, "^\d{8}$") {
;        MsgBox "必须输入8位纯数字日期"
;        return
;    }
;    global InputDate := ib.Value
;    global Counter := 1   ; 重置计数器
;}
;d::
;{
;    global InputDate, Counter
;    if (InputDate = "") {
;        MsgBox "请先按 A 输入日期"
;        return
;    }
;    suffix := Format("{:03}", Counter)
;    RenameWithSuffix(suffix)
;    Counter++
;}
;Numpad1::RenameWithSuffix("001")
;Numpad2::RenameWithSuffix("002")
;Numpad3::RenameWithSuffix("003")
;Numpad4::RenameWithSuffix("004")
;Numpad5::RenameWithSuffix("005")
;Numpad6::RenameWithSuffix("006")
;Numpad7::RenameWithSuffix("007")
;Numpad8::RenameWithSuffix("008")
;
;
;#HotIf
;RenameWithSuffix(suffix)
;{
;    global InputDate
;    ; 拼接最终字符串
;    finalText := "GZTD" InputDate suffix
;    ; 发送 F2
;    Send "{F2}"
;    ; 等待窗口出现
;    if !WinWait("图片信息 - 2345看图王 ahk_class #32770", , 2) {
;        MsgBox "未检测到“图片信息”窗口"
;        return
;    }
;    hwnd := WinExist("图片信息 - 2345看图王 ahk_class #32770")
;    ; 清空文本
;    ControlSetText("", "RCEdit7", hwnd)
;    Sleep 50
;    EditPaste(finalText, "RCEdit7", hwnd)
;    Sleep 100
;    ; 再读取确认
;    currentText := ControlGetText("RCEdit7", hwnd)
;    if (currentText != finalText) {
;        MsgBox "写入失败:`n" currentText
;        return
;    }
;    ; 确认
;    Send "{Enter}"
;    Sleep 100
;    Send("{PgDn}")
;}