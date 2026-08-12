Static7_input(mode := 0) {
    global Proxy1, Proxy2, Proxy3, Proxy4, Proxy5, UCADtitleTemp
    KeyWait("LWin")
    KeyWait("Alt")
    KeyWait("Space")
    Thread("NoTimers", true)
    clash()
    UCADinputID := WinExist("UCAD-Lekkerland ahk_exe UCADinput.exe")
    classNN := ControlGetClassNN(ControlGetFocus("A"))
    ControlText := ControlGetText("Static7", "UCAD-Lekkerland ahk_exe UCADinput.exe")
    if (mode = 1) {
        if (ControlText = "电子票据代码") {
            ; SendText(Proxy1)
            ControlSetText(Proxy1, classNN, "ahk_id " UCADinputID)
            Exit()
        }
        if (ControlText = "电子校验码") {
            ; SendText(Proxy3)
            ControlSetText(Proxy3, classNN, "ahk_id " UCADinputID)
            Exit()
        }
        if (ControlText = "收据类型") {
            Send("{Backspace}")
            Sleep(10)
            Send("{Down 3}")
            Send("{Enter}")
            Sleep(10)
            Send("{Backspace}")
            Sleep(20)
            Send("{Down}")
            Send("{Enter}")
            Send("{Enter}")
            GroupClose("WinPhotolist", "A")
            Exit()
        }
    }
    if (mode = 2) {
        if (ControlText = "电子票据代码") {
            Send("{Enter}")
            Exit()
        }
        if (ControlText = "电子校验码") {
            Send("{Enter}")
            Exit()
        }
        if (ControlText = "收据类型") {
            Send("{Backspace}")
            Sleep(20)
            Send("{Down 5}")
            Send("{Enter}")
            Sleep(20)
            Send("{Backspace}")
            Sleep(10)
            Send("{Down}")
            Send("{Enter}")
            Send("{Enter}")
            GroupClose("WinPhotolist", "A")
            Exit()
        }
    }
    if (mode = 3) {
        if (ControlText = "电子票据代码") {
            ; Send(Proxy1)
            ControlSetText(Proxy1, classNN, "ahk_id " UCADinputID)
            Exit()
        }
        if (ControlText = "电子校验码") {
            ; Send(Proxy3)
            ControlSetText(Proxy3, classNN, "ahk_id " UCADinputID)
            Exit()
        }
        if (ControlText = "收据类型") {
            Send("{Backspace}")
            Sleep(25)
            Send("{Down 4}")
            Send("{Enter}")
            Sleep(20)
            Send("{Backspace}")
            Sleep(20)
            Send("{Down}")
            Send("{Enter}")
            Send("{Enter}")
            Exit()
        }
    }
    if (ControlText = "电子票据号码") || (ControlText = "票据号") {
        ; SendText(Proxy2)
        ControlSetText(Proxy2, classNN, "ahk_id " UCADinputID)
        Exit()
    }
    if (ControlText = "票据总金额") || (ControlText = "开票金额") {
        ; SendText(Proxy5)
        ControlSetText(Proxy5, classNN, "ahk_id " UCADinputID)
        A_Clipboard := Proxy5
        ToolTip("总金额复制到粘贴板")
        SetTimer(() => ToolTip(), -1000)
        Exit()
    }
    if (ControlText = "开票时间") {
        ; SendText(Proxy4)
        ControlSetText(Proxy4, classNN, "ahk_id " UCADinputID)
        Exit()
    }
    if (ControlText = "交款人姓名") {
        Send("{Enter}")
        Exit()
    }
}
ExecuteFillLogic(Mode) {
    static SZ7047HBX := false
    global Proxy1, Proxy2, Proxy3, Proxy4, Proxy5, UCAD_title
        , isBlockPageDown, unacceptable
    Thread("NoTimers", true)
    Thread("Priority", 114514)
    KeyWait "Alt"
    KeyWait("Space")
    BlockInput("Send")
    if (Mode = 1) {
        Static7_input(1)
    } else if (Mode = 2) {
        Static7_input(2)
    } else if (Mode = 3) {
        Static7_input(3)
    } else {
        ToolTip("不支持其他参数")
        SetTimer(() => ToolTip(), -2000)
        BlockInput("Off")
        return
    }
    ControlText := ControlGetText("Static7", "A")
    if (ControlText != "是否电子票据") {
        ToolTip("此处不填充")
        SetTimer(() => ToolTip(), -1000)
        BlockInput("Off") ; 记得解锁
        return
    }
    if (Mode = 1) {
        if (Proxy3 = "") {
            ToolTip("校验码不存在。")
            SetTimer(() => ToolTip(), -2000)
            BlockInput("Off")
            return
        }
    } else if (Mode = 2) {
        if (Proxy3 != "") {
            ToolTip("可能按键错误 (模式2要求无校验码)")
            SetTimer(() => ToolTip(), -2000)
            BlockInput("Off")
            return
        }
    } else if (Mode = 3) {
        if not (RegExMatch(Proxy3, "^\d{20}$")) {
            ToolTip("校验码需要20位")
            SetTimer(() => ToolTip(), -2000)
            BlockInput("Off")
            return
        }
    } else {
        ToolTip("不支持其他参数")
        SetTimer(() => ToolTip(), -2000)
        BlockInput("Off")
        return
    }
    activeTitle := WinGetTitle("UCAD-Lekkerland")
    if !InStr(activeTitle, UCAD_title) {
        ToolTip("扫描和填充不是同一页")
        SetTimer(() => ToolTip(), -2000)
        BlockInput("Off")
        return
    }
    RandInit(20, 50)
    ; WinSetAlwaysOnTop(1, "UCAD-Lekkerland")
    WinActivate("UCAD-Lekkerland")
    RegExMatch(activeTitle, "\d{20}", &match)
    fullNumber := (match && match[0])
    combined := SubStr(fullNumber, 5, 2)
    if (combined = "13") {
        SZ7047HBX := true
    } else {
        SZ7047HBX := false
    }
    if undefined_A {
        SetControlDelay 60
    } else if undefined_B {
        SetControlDelay 150
    } else {
        SetControlDelay RandInit(1, 50)
    }
    UCADinputID := WinExist("UCAD-Lekkerland ahk_exe UCADinput.exe")
    classNN := ControlGetClassNN(ControlGetFocus("A"))
    ; 6.1 是否电子票据 (Y/N)
    charYN := (Mode = 1) ? "Y" : "N"
    ; Send(charYN)
    ControlSetText(charYN, classNN, "ahk_id " UCADinputID)
    Send("{Enter}")
    if !CheckStatic7("电子票据代码")
        return
    RandInit(40, 80)
    if (Mode = 2) {
        Send("{Enter}")
        Sleep(50)
    } else {
        ; SendText(Proxy1)
        ControlSetText(Proxy1, classNN, "ahk_id " UCADinputID)
        Sleep(50)
        Send("{Enter}")
    }
    if !CheckStatic7("电子票据号码")
        return
    Sleep(50)
    ControlSetText(Proxy2, classNN, "ahk_id " UCADinputID)
    Sleep(50)
    Send("{Enter}")
    if !CheckStatic7("电子校验码")
        return
    if (Mode = 2) {
        Send("{Enter}")
    } else {
        ControlSetText(Proxy3, classNN, "ahk_id " UCADinputID)
        Sleep(50)
        Send("{Enter}")
    }
    Sleep(80)
    if !CheckStatic7("收据类型")
        return
    if (Mode = 1) {
        downCount := 3
    } else if (Mode = 2) {
        downCount := 5
    } else if (Mode = 3) {
        downCount := 4
    } else {
        ToolTip("不支持其他参数")
        SetTimer(() => ToolTip(), -2000)
        BlockInput("Off")
        return
    }
    Send("{Backspace}")
    Sleep(50)
    Send("{Down " . downCount . "}")
    Send("{Enter}")
    Sleep(50)
    Send("{Backspace}")
    Send("{Down}")
    Sleep(50)
    Send("{Enter}")
    Sleep(50)
    Send("{Enter}")
    Sleep(100)
    if (Mode = 1 && Proxy4 = "") {
        BlockInput("Off")
        WinSetAlwaysOnTop(0, "UCAD-Lekkerland")
        isBlockPageDown := true
        SetTimer(EnablePageDown, -2000)
        ToolTip("记得填写日期和金额`n脚本在随后2秒内禁用了PageDown(翻页)")
        SetTimer(() => ToolTip(), -2500)
        return
    }
    if !CheckStatic7("开票时间")
        return
    ControlSetText(Proxy4, classNN, "ahk_id " UCADinputID)
    Send("{Enter}")
    if !CheckStatic7("开票金额")
        return
    ControlSetText(Proxy5, classNN, "ahk_id " UCADinputID)
    if (SZ7047HBX) {
        if WinWaitActive("错误信息", , 1) {
            WinClose("错误信息")
            if WinWaitActive("UCAD-Lekkerland", , 1) {
                Sleep(50)
                ControlSetText(Proxy5, classNN, "ahk_id " UCADinputID)
            } else {
                ; 什么都不做
            }
        }
        else {
            ; 什么都不做
        }
    }
    GroupClose("WinPhotolist", "A")
    UCADtitleTemp := ""
    Proxy1 := ""
    Proxy2 := ""
    Proxy3 := ""
    Proxy4 := ""
    Proxy5 := ""
    A_Clipboard := ""
    BlockInput("Off")
    WinSetAlwaysOnTop(0, "UCAD-Lekkerland")
    ToolTip("填充完成")
    SetTimer(() => ToolTip(), -1000)
}
CheckStatic7(expected) {
    ControlText := ControlGetText("Static7", "UCAD-Lekkerland ahk_exe UCADinput.exe")
    if (ControlText != expected) {
        ToolTip('不是' expected '，停止运行')
        SetTimer(() => ToolTip(), -4000)
        BlockInput("Off")
        return false
    }
    return true
}

CQR_pic(mode := 0) {
    global UCADtitleTemp, UCAD_title, QRResearchFilePath
    If !WinExist("UCAD-Lekkerland") {
        Send(A_ThisHotkey)
        Exit
    }
    if WinExist("FormScreen ahk_class TFormScreen") {
        WinClose("QR Research ahk_exe CQR.exe")
    }
    if !FileExist("同步.bat") {
        SetCapsLockState(!GetKeyState("CapsLock", "T"))
        Exit
    }
    UCADtitleTemp := ""
    if FileExist(QRResearchFilePath)
        FileDelete(QRResearchFilePath)
    winTitle := WinGetTitle("UCAD-Lekkerland")
    if RegExMatch(winTitle, "\d{20}-\d{3}_\d{4}", &matched) {
        UCADtitleTemp := (matched && matched[0])
        ToolTip("识别文件名: " UCADtitleTemp, 20, -20)
        SetTimer(() => ToolTip(), -3000)
    } else {
        ToolTip("未识别到文件名", 20, 20)
        SetTimer(() => ToolTip(), -3000)
    }
    if (mode = 1) {
        QRTitle := "QR Research ahk_exe CQR.exe"
        if !WinExist(QRTitle) {
            try WinClose "ahk_exe CQR.exe"
            Run("D:\program\QR_Research\CQR.exe") ; Run_AsUser
            WinWait(QRTitle, , 2)
            Sleep(100)
        }
        if !ControlGetChecked("TCheckBox1", QRTitle) {
            ControlSetChecked 1, "TCheckBox1", QRTitle
        }
        try WinClose "FormScreen ahk_class TFormScreen"
        If WinWait(QRTitle, , 2) {
            Sleep(20)
            WinMove(A_ScreenWidth, A_ScreenHeight)
            Sleep(100)
            PostMessage(0x111, 13, 0, , QRTitle)
            ; ControlSend "^m"
            ; MenuSelect(QRTitle, , "工具", "区域解码")
        }
        Exit
    }
    if (mode = 2) {
        A_Clipboard := ""
        Umi_pid := ProcessExist("Umi-OCR.exe")
        if Umi_pid {
            DetectHiddenWindows(true)
            WinActivate("Umi-OCR")
            Sleep(50)
            Send("{F24}")
            if !ClipWait(3)
                Exit
            clip := A_Clipboard
            Sleep(10)
            FileAppend(clip "`n", QRResearchFilePath)
            return
        }
        Run("D:\program\Umi-OCR\Umi-OCR.exe")
        return
    }
}
Umi_OCR_hotkey() {
    ; 声明需要访问或修改的全局变量
    global QRResearchFilePath, UCADtitleTemp, UCAD_title
    global commandLine := ""
    Thread("NoTimers", true)
    A_Clipboard := ""
    ; 关闭截图窗口 (如果有)
    if WinExist("FormScreen ahk_class TFormScreen")
        WinClose
    if FileExist(QRResearchFilePath)
        FileDelete(QRResearchFilePath)
    ; 获取 PID，需处理窗口不存在的情况
    try {
        activeProcessID := WinGetPID("UCAD-Lekkerland")
    } catch {
        ToolTip("未获取活动窗口进程的命令行信息")
        SetTimer(() => ToolTip(), -2000)
        return
    }
    ; 假设 GetCommandLineByPID 和 ExtractSPath 是外部定义的函数
    commandLine := GetCommandLineByPID(activeProcessID)
    if (commandLine != "") {
        sPath := ExtractSPath(commandLine)
        try {
            winTitle := WinGetTitle("UCAD-Lekkerland")
        } catch {
            return ; 防止获取标题时窗口已关闭
        }
        ; RegExMatch v2 返回匹配对象，赋值给 matched
        if RegExMatch(winTitle, "\d{20}-\d{3}_\d{4}", &match) {
            UCADtitleTemp := match[0]
            ToolTip("识别文件名: " UCADtitleTemp, 20, -20)
            SetTimer(() => ToolTip(), -3000)
            jpgFileName := UCADtitleTemp ".jpg"
            fullImagePath := sPath "\" jpgFileName
            if !FileExist(fullImagePath) {
                ; 获取正则子组 [(\d+)]
                if RegExMatch(winTitle, "\[(\d+)\]", &bracketMatch) {
                    ; InStr v2 反向搜索使用负数 (-1 代表从末尾开始)
                    parentPath := SubStr(sPath, 1, InStr(sPath, "\", false, -1) - 1)
                    sPath := parentPath "\" bracketMatch[1] ; 获取第一个子组内容
                    fullImagePath := sPath "\" jpgFileName
                }
            }
            Sleep(20)
            ; =======================================================
            ; 核心修改：Python 尝试识别 -> 失败或空 -> Umi-OCR 兜底
            ; =======================================================
            PyScript := A_ScriptDir "\opencv_3rdparty-wechat_qrcode\qr_api.py"
            ; PyScript := A_ScriptDir "\opencv_3rdparty-wechat_qrcode\WeChatQRCode.exe"
            TempOutFile := A_Temp "\qr_result_" A_TickCount ".txt"
            ; 默认开启后备模式
            RunFallback_UmiOCR := true
            ; 1. 尝试调用 Python
            if FileExist(PyScript) {
                ; 构建命令: 使用单引号包裹字符串，内部的双引号无需转义，更加清晰
                ; RunCmd := A_ComSpec ' /c ""' PyScript '" "' fullImagePath '" > "' TempOutFile '""'
                RunCmd := A_ComSpec ' /c python "' PyScript '" "' fullImagePath '" > "' TempOutFile '"'
                try {
                    DriveStatus := DriveGetStatus("R:\")
                    if (DriveStatus = "Ready")
                    {
                        TempDir := "R:\PyInstallerTemp"
                        if !DirExist(TempDir)
                            DirCreate(TempDir)
                        EnvSet("TEMP", TempDir)
                        EnvSet("TMP", TempDir)
                    }
                    ; RunWait v2 返回 ExitCode
                    ExitCode := RunWait(RunCmd, , "Hide")
                    ; 检查 Python 是否正常跑完 (ExitCode = 0)
                    if (ExitCode = 0) {
                        FileEncoding("UTF-8")
                        try {
                            if FileExist(TempOutFile) {
                                QRResult := FileRead(TempOutFile)
                                FileDelete(TempOutFile)
                                QRResult := Trim(QRResult, " `t`n`r")
                                ; 2. 检查识别结果
                                if (QRResult != "") {
                                    ; 【情况A】：Python 成功识别到了内容
                                    FileAppend(QRResult "`n", QRResearchFilePath)
                                    ; 既然识别成功了，就关闭后备模式
                                    RunFallback_UmiOCR := false
                                }
                            }
                        }
                    }
                } catch {
                    ; 运行出错时保持默认 RunFallback_UmiOCR = true
                }
            }
            ; 3. 执行后备方案
            if (RunFallback_UmiOCR) {
                ToolTip("Python未识别，尝试 Umi-OCR")
                SetTimer(() => ToolTip(), -2000)
                if !FileExist("D:\program\Umi-OCR\Umi-OCR.exe")
                    MsgBox("找不到 Umi-OCR.exe")
                else
                ; Run 命令的参数也是表达式，注意引号的拼接
                    Run('"D:\program\Umi-OCR\Umi-OCR.exe" --qrcode_read "' fullImagePath '" --output_append "' QRResearchFilePath '"')
            }
        } else {
            ToolTip("未在窗口标题中找到jpg文件名")
            SetTimer(() => ToolTip(), -2000)
        }
    } else {
        ToolTip("未获取活动窗口进程的命令行信息")
        SetTimer(() => ToolTip(), -2000)
    }
}
Fallback_OCR(mode := 0) {
    global UCADtitleTemp, UCAD_title
    if (mode = 1) {
        A_Clipboard := ""
        Click("90, 175")
        Sleep(10)
        Send("^a")
        Sleep(40)
        Send("^c")
        if !ClipWait(1)
            return
    }
    Sleep(10)
    clip := A_Clipboard
    Sleep(10)
    FileAppend(clip "`r`n", QRResearchFilePath)
    return
}
