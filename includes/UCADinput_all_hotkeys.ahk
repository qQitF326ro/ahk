#HotIf WinActive("影像擦除 ahk_exe CLICImgCheck.exe")
a:: PostMessage(0x00F5, 0, 0, "Button8")
f:: PostMessage(0x00F5, 0, 0, "Button2")
CapsLock:: Send("{Delete}")
#HotIf WinActive("ahk_exe CLICImgCheck.exe", , "SendError")
CapsLock:: {
    CoordMode "Mouse", "Window"
    title := WinGetTitle("A")
    if (title = "") {
        WinActivate("中国人寿理赔影像处理工具 ahk_exe CLICImgCheck.exe")
    }
    outText := ControlGetText("Edit3", "中国人寿理赔影像处理工具")
    if (outText ~= "i)明细|无医保|混合") {
        msgResult := MsgBox("备注`"明细|无医保|混合`"，是否继续？", , 4)
        if (msgResult = "No")
            return
    }
    Sleep(50)
    PostMessage(0x00F5, 0, 0, "Button13")
    StartTime := A_TickCount
    loop {
        if WinActive("提示") {
            Sleep(100)
            PostMessage(0x00F5, 0, 0, "Button1", "提示")
            if WinWaitActive("医保类型", , 2) {
                Sleep(200)
                if WinActive("医保类型") {
                    Sleep(200)
                    Click("110, 100")
                    break
                }
            }
        }
        if WinActive("医保类型") {
            Sleep(200)
            Click("110, 100")
            break
        }
        if (A_TickCount - StartTime > 5000) {
            ToolTip("超时（5秒），停止检查")
            SetTimer(() => ToolTip(), -2000)
            return
        }
        Sleep(200)
    }
}
#HotIf WinActive("录入比较的比较 ahk_exe UCADinput.exe")
^Numpad5:: {
    Thread("Priority", 114514)
    ControlText := ControlGetText("Static7", "A")
    if (ControlText != "是否电子票据") {
        ToolTip("此处不填充")
        SetTimer(() => ToolTip(), -1000)
        return
    }
    KeyWait("Ctrl")
    WinSetAlwaysOnTop(1, "UCAD-Lekkerland")
    Sleep(20)
    Loop {
        Sleep(20)
        Send("{Down}")
        ControlText := ControlGetText("Static7", "UCAD-Lekkerland ahk_exe UCADinput.exe")
        if (ControlText = "收据类型")
            break
    }
    Send("{Backspace}")
    Send("{Down 3}")
    Sleep(25)
    Send("{Enter}")
    Sleep(25)
    Send("{Down}")
    Sleep(25)
    Send("{Enter}")
    WinSetAlwaysOnTop(0, "UCAD-Lekkerland")
}
#HotIf WinActive("Login ahk_exe UCADinput.exe")
Space:: LoginUCADinput("Space")
#HotIf WinActive("登录 ahk_exe UCADinput.exe")
Space::
LoginUCADinput(ThisHotkey) {
    Send("{Text}chenc")
    Send("{Tab}")
    Send("{Text}cc123")
}
#HotIf WinActive("ahk_exe Datum_Android.exe")
!F4:: ForcedWinKill()
#HotIf WinActive("ahk_exe UCADinput.exe")
\::Enter
!F4:: ForcedWinKill()
!f:: {
    activeProcessID := WinGetPID("A")
    winTitle := WinGetTitle("UCAD-Lekkerland")
    commandLine := GetCommandLineByPID(activeProcessID)
    if (commandLine != "") {
        sPath := ExtractSPath(commandLine)
    }
    if RegExMatch(winTitle, "\d{20}-\d{3}_\d{4}", &matched)
        UCADtitleTemp := (matched && matched[0])
    if !FileExist(sPath) {
        if RegExMatch(winTitle, "\[(\d+)\]", &bracketMatch) {
            parentPath := SubStr(sPath, 1, InStr(sPath, "\", false, -1) - 1)
            sPath := parentPath . "\" . bracketMatch[1]
        }
    }
    jpgFileName := UCADtitleTemp . ".jpg"
    fullImagePath := sPath . "\" . jpgFileName
    if FileExist(fullImagePath) {
        Run_AsUser(fullImagePath)
        return
    }
    Run_AsUser(sPath)
}
ForcedWinKill()
{
    pid := WinGetPID("A")
    title := WinGetTitle("A")
    if pid {
        msgResult := MsgBox("是否需要强制退出：`n" title, "是否要强制退出", 4132)
        if (msgResult = "Yes") {
            RunWait("taskkill /f /t /pid " pid, , "Hide")
        }
    }
}
#HotIf WinActive("医院代码查询 ahk_exe UCADinput.exe")
!a::Send "{F2}"
!z::ControlFocus("Edit1")
#HotIf WinActive("疾病诊断代码查询 ahk_exe UCADinput.exe")
!a::Send "{F2}"
!z::ControlFocus("Edit1")
#HotIf WinActive("目录明细代码查询 ahk_exe UCADinput.exe")
!x::ControlFocus("Edit1")
!z:: Send("{Text}\")
!a:: PostMessage(0x00F5, 0, 0, "Button24")
#HotIf WinActive("ahk_group WinPhotolist")
CapsLock:: CQR_pic(1)
XButton1:: CQR_pic(1)
XButton2:: CQR_pic(2)
1:: CQR_pic(1)
2:: CQR_pic(2)
#HotIf WinActive("UCAD-Lekkerland ahk_exe UCADinput.exe") or Null_title_UCADinput()
#Numpad1:: Static7_input(1)
#Numpad3:: Static7_input(2)
#Numpad5:: Static7_input(3)
Null_title_UCADinput() {
    title := WinGetTitle("A")
    if (title = "") && WinActive("ahk_exe UCADinput.exe") {
        return true
    }
    return false
}
#HotIf WinActive("ahk_group AutoUCADinput")
CapsLock:: Umi_OCR_hotkey()
XButton1:: CQR_pic(1)
XButton2:: CQR_pic(2)
F1:: CQR_pic(1)
F2:: CQR_pic(2)
!a:: ExecuteFillLogic(1)
!d:: ExecuteFillLogic(2)
!w:: ExecuteFillLogic(3)
!Numpad1:: ExecuteFillLogic(1)
!Numpad3:: ExecuteFillLogic(2)
!Numpad5:: ExecuteFillLogic(3)
space & Numpad1:: ExecuteFillLogic(1)
space & Numpad3:: ExecuteFillLogic(2)
space & Numpad5:: ExecuteFillLogic(3)
#HotIf WinActive("UCAD-Lekkerland")
Tab:: Send("^p")
#up:: Click("WheelUp")
#Down:: Click("WheelDown")
^left:: Send("{backspace}")
^right:: Send("{delete}")
space & Up:: Send("^e")
space & Down:: Send("^d")
space & Left:: Send("^s")
space & Right:: Send("^f")
space & z:: Send("^z")
space & v:: Send("^v")
space & a:: Send("^q")
space & s:: Send("^q")
space & d:: Send("^w")
space & f:: Send("^w")
space & NumpadAdd:: Send("^{NumpadAdd}")
space & NumpadSub:: Send("^{NumpadSub}")
!Up:: Send("{F11}")
!Down:: Send("{F12}")
^Up:: Input_YorN(1)
^Down:: Input_YorN(2)
#HotIf WinActive("框位置调整 ahk_exe UCADinput.exe")
Space::
MButton:: {
    CoordMode("Mouse", "Window")
    Click("400 50")
    if !WinWaitActive("一个框变成一行", , 2)
        return
    Sleep(80)
    Send("{Enter}")
    if !WinWaitActive("UCAD-Lekkerland", , 2)
        return
    Sleep(80)
    Send("{PgDn}")
    return
}
