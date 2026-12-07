#HotIf
!F7:: {
    global InputMode
    InputMode := !InputMode
    ToolTip "发送 ^+f: " (InputMode ? "开启" : "关闭")
    SetTimer () => ToolTip(), -1000
}
Pause:: Pause -1
#SuspendExempt
~ScrollLock:: Suspend
PrintScreen:: Reload
#SuspendExempt False
~Alt:: Send "{Blind}{vkE8}"
~LWin:: Send "{Blind}{vkE8}"
^+F11::RestartScript("admin")
^+F12::RestartScript("user")
; ============================================================
; 以指定权限重新运行当前脚本
;
; Permission:
;   "user"  - 普通用户权限
;   "admin" - 管理员权限
; ============================================================

RestartScript(Permission) {
    Permission := StrLower(Permission)

    if (Permission != "user" && Permission != "admin") {
        throw ValueError(
            'Permission 只能是 `"user`" 或 `"admin`"。',
            -1,
            Permission
        )
    }

    ; --------------------------------------------------------
    ; 当前已经是目标权限，无需重新启动
    ; --------------------------------------------------------

    if (Permission = "admin" && A_IsAdmin)
        return

    if (Permission = "user" && !A_IsAdmin)
        return


    ; --------------------------------------------------------
    ; 管理员权限启动
    ; --------------------------------------------------------

    if (Permission = "admin") {
        if A_IsCompiled {
            Run '*RunAs "' A_ScriptFullPath '"'
        } else {
            Run '*RunAs "' A_AhkPath '" "' A_ScriptFullPath '"'
        }

        ExitApp
    }


    ; --------------------------------------------------------
    ; 普通用户权限启动
    ;
    ; 必须传递 /restart。
    ; 否则新实例会再次执行顶部的自动提权逻辑。
    ; --------------------------------------------------------

    if A_IsCompiled {
        Run_AsUser(
            A_ScriptFullPath,
            "/restart",
            A_ScriptDir
        )
    } else {
        Run_AsUser(
            A_AhkPath,
            '/restart "' A_ScriptFullPath '"',
            A_ScriptDir
        )
    }

    ExitApp
}

#z:: {
    CoordMode("Mouse", "Screen")
    GroupActivate("ZGRS_Program", "R")
    Sleep(50)
    if WinActive("UCAD-Lekkerland") {
        Click(PosX ", " PosY)
        return
    }
    if WinActive("代码查询 ahk_exe UCADinput.exe") {
        Try ControlFocus("Edit1", "代码查询 ahk_exe UCADinput.exe")
        return
    }
    if WinActive("中国人寿理赔影像处理工具") {
        Click("130, 150, 0")
        return
    }
    If WinExist("Everything ahk_exe Everything.exe") {
        WinActivate
        return
    }
    If WinExist("ahk_class CASCADIA_HOSTING_WINDOW_CLASS ahk_exe WindowsTerminal.exe") {
        WinActivate
        return
    }
    Click(PosX, PosY, 0)
}
#e:: {
    DetectHiddenWindows 1
    If WinActive("ahk_class CabinetWClass") {
        Send "^t"
        return
    }
    If WinExist("ahk_class CabinetWClass")
        WinActivate
        
    else
        Run "::{20D04FE0-3AEA-1069-A2D8-08002B30309D}"
}
#c:: {
    if !WinExist("ahk_class EmEditorMainFrame3") {
        Run_AsUser(EmEditorPath)
        return
    }
    GroupActivate("WinEditlist", "R")
}
^+z:: {
    ProcessClose("2345PicCapture.exe")
    Run("D:\program\2345pic\Bin\2345PicCapture.exe")
}
#w:: {
    if WinExist("ahk_class Photoshop") {
        CoordMode("Mouse", "Screen")
        WinActivate("ahk_class Photoshop")
        Sleep(200)
        Click(PosX, PosY)
        return
    }
    Run_AsUser(psExe)
}
#f:: {
    if ProcessExist("Umi-OCR.exe") {
        Run('"D:\program\Umi-OCR\Umi-OCR.exe" "--show"')
        return
    }
    Run('"D:\program\Umi-OCR\Umi-OCR.exe" "--hide"')
}
#g:: {
    if WinExist("汉字宝典") {
        WinActivate
        return
    }
    Run_AsUser("D:\program\汉字宝典\汉字宝典.exe")
}
#a:: {
    if WinExist("ahk_class TscShellContainerClass") {
        WinMove(475, 0)
        WinActivate
        return
    }
    Run_AsUser("mstsc.exe")
}
#j:: {
    if WinExist("计算器") {
        WinActivate("计算器 ahk_class ApplicationFrameWindow")
        return
    }
    Run_AsUser("calc.exe")
}
#s:: {
    DetectHiddenWindows(0)
    If WinActive("ahk_class SkinDialog") {
        WinMinimize
    } else {
        OutputVar := WinGetID("ahk_class SkinDialog", , "内网通")
        WinActivate("ahk_id " OutputVar)
    }
}

#Esc:: ExitApp()
+!a:: {
    WinSetAlwaysOnTop(-1, "A")
    WinSetExStyle("^0x80", "A")
    WinSetExStyle("^0x00000200", "A")
}
#F12:: {
    msgResult := MsgBox("确定让电脑休眠?", , 4)
    if (msgResult = "Yes") {
        Sleep(1000)
        ; 参数 #1: 使用 1 代替 0 来进行休眠而不是挂起.
        ; 参数 #2: 使用 1 代替 0 来立即挂起而不询问每个应用程序以获得许可.
        ; 参数 #3: 使用 1 而不是 0 来禁止所有的唤醒事件.
        DllCall("PowrProf\SetSuspendState", "Int", 1, "Int", 0, "Int", 1)
    }
}
+!q:: {
    ; CoordMode("Mouse", "Screen")
    MouseGetPos(&MouseX, &MouseY, &winid, &OutputVarControl)
    If WinActive("ahk_class Photoshop") {
        title := WinGetTitle("A")
        if RegExMatch(title, "^(.*?)\s*@", &m)
            A_Clipboard := m[1]
        return
    }
    ; 1. 检查是否有控件
    if (OutputVarControl = "") {
        try {
            title := WinGetTitle("ahk_id " winid)
            if (title != "") {
                A_Clipboard := title
                ShowTextGUI(title, MouseX, MouseY)
            }
        }
        return
    }
    if InStr(OutputVarControl, "List") {
        try {
            ; ListViewGetContent 获取所有行和列的文本
            fullText := ListViewGetContent("", OutputVarControl, "ahk_id " winid)
            if (fullText != "") {
                A_Clipboard := fullText
                ShowTextGUI(fullText, MouseX, MouseY)
                return ; 成功获取，退出
            }
        } catch {
            ; 如果 ListView 获取失败，继续尝试下面的普通获取
        }
    }
    try {
        textVal := ControlGetText(OutputVarControl, "ahk_id " winid)
        if (textVal != "") {
            ; 正则清理
            textVal := RegExReplace(textVal, "^包名:\s*", "")
            A_Clipboard := textVal
            ; 你的特定业务逻辑
            if WinActive("UCAD-Lekkerland") || WinActive("中国人寿理赔影像处理工具") {
                if (StrLen(textVal) >= 6) {
                    New1 := SubStr(textVal, 5, 2)
                    if (New1 == "11") {
                        UnzipFile("11", textVal) ; 请确保此函数已定义
                    } else if (New1 == "13") {
                        UnzipFile("13", textVal)
                    }
                }
            }
            ShowTextGUI(textVal, MouseX, MouseY)
        } else {
            throw Error("Empty Text")
        }
    } catch {
        ToolTip("未能获取控件文本内容", MouseX, MouseY)
        SetTimer(() => ToolTip(), -2000)
    }
}
ShowTextGUI(TextToShow, PosX, PosY) {
    global TextGUI
    GuiY := PosY + 20
    TextGUI := Gui("+AlwaysOnTop +ToolWindow")
    TextGUI.BackColor := "F0F0F0"
    TextGUI.MarginX := 10, TextGUI.MarginY := 10
    TextGUI.SetFont("s10", "Microsoft YaHei")
    TextGUI.Add("Edit", "ReadOnly", TextToShow)
    TextGUI.Title := "获取的文本内容"
    TextGUI.Show("x" . PosX . " y" . GuiY . " AutoSize")
    SetTimer(AutoCloseTextGUI, -6000)
}
AutoCloseTextGUI() {
    global TextGUI
    TextGUI.Destroy()
    return
}
; 解压文件的函数
UnzipFile(type, fileNumber) {
    global PosX, PosY
    ; 根据类型构建不同的路径
    if (type = "13") {
        path := "\\192.168.31.224\Disco文件服务器\SZ7047-2024\SZ7047-2024-HBX\"
        zipName := SubStr(fileNumber, 1, InStr(fileNumber, "-") - 1) ".zip"
    } else if (type = "11") {
        path := "\\192.168.31.224\Disco文件服务器\SZ7047-2024\SZ7047-2024-BJ\"
        zipName := SubStr(fileNumber, 1, InStr(fileNumber, "-") - 1) ".zip"
    }
    ; 构建文件路径
    filePath := path fileNumber "\公共目录\" zipName
    ; 检查文件是否存在
    if (!FileExist(filePath)) {
        ToolTip("文件不存在：`n" filePath)
        SetTimer(() => ToolTip(), -2500)
        return
    }
    ; 目标解压目录
    targetDir := "D:\12abc\test"
    ; 确保目标目录存在
    if (!FileExist(targetDir)) {
        DirCreate(targetDir)
    }
    ; WinRAR 路径
    winrarPath := "C:\Program Files\WinRAR\WinRAR.exe"
    ; 检查 WinRAR 是否存在
    if (!FileExist(winrarPath)) {
        MsgBox("WinRAR 未找到：`n" winrarPath)
        return
    }
    ; 构建解压命令
    ; x: 解压到完整路径
    ; -o+: 覆盖所有文件
    ; -ibck: 在后台运行
    cmd := "`"" winrarPath "`" x -o+ -ibck `"" filePath "`" `"" targetDir "\`""
    ; 执行解压命令
    RunWait(cmd, , "Hide")
    ; 显示完成消息
    ToolTip("解压完成！`n源文件：" filePath "`n目标目录：" targetDir, PosX, PosY)
    SetTimer(() => ToolTip(), -2500)
}
; ============================================================
; 手动关闭/恢复鼠标准星（Ctrl+Alt+Win+E）
; 只切换脚本内的手动开关，进程启动/关闭统一由 CheckWindowCondition()
; 依据当前活动窗口执行，避免重复启动或影响其他程序。
; ============================================================
#^e:: {
    global CrosshairManualOff

    CrosshairManualOff := !CrosshairManualOff
    if CrosshairManualOff
        StopCrosshairProcess()
    ToolTip(CrosshairManualOff
        ? "准星：手动关闭（切换窗口后恢复自动）"
        : "准星：自动模式")
    SetTimer(() => ToolTip(), -1500)
}
#HotIf