GetSelectedFiles() {
    files := []
    ; 获取当前活跃的资源管理器窗口
    hWnd := WinExist("A")
    for window in ComObject("Shell.Application").Windows {
        ; 匹配当前窗口句柄
        if (window.HWND = hWnd) {
            try {
                selected := window.Document.SelectedItems
                if (selected.Count > 0) {
                    loop selected.Count {
                        item := selected.Item(A_Index - 1)
                        files.Push(item.Path)
                    }
                }
            }
            break
        }
    }
    return files
}
GetExplorerPath(targetHwnd := 0) {
    if !targetHwnd
        targetHwnd := WinExist("A")
    if !targetHwnd
        return ""
    for window in ComObject("Shell.Application").Windows {
        try {
            if (window.HWND = targetHwnd) {
                path := window.Document.Folder.Self.Path
                return path
            }
        } catch {
            continue
        }
    }
    return ""
}
ActiveWinClassContains(Text) {
    hwnd := WinActive("A")
    return hwnd && InStr(WinGetClass(hwnd), Text, false)
}
ClashRule(check) {
    for ip in SysGetIPAddresses() {
        if (ip = check)
            return true
    }
    return false
}
RandInit(min, max) {
    return Random(min, max)
}
Run_AsUser(Program, Parameters := "", WorkingDir := "") {
    ; 如果没传 WorkingDir，则自动提取
    if (WorkingDir = "") {
        SplitPath(Program, , &WorkingDir)
    }
    shellApp := ComObject("Shell.Application")
    shellWindows := shellApp.Windows.FindWindowSW(0, 0, 8, 0, 1)
    if (shellWindows) {
        shellWindows.Document.Application.ShellExecute(
            Program,
            Parameters,
            WorkingDir,
            "open",
            1
        )
    } else {
        MsgBox "无法获取 Explorer 句柄"
    }
}
GetProcessUser(PID)
{
    try {
        wmi := ComObjGet("winmgmts:")
        query := "Select * From Win32_Process Where ProcessId=" PID
        for proc in wmi.ExecQuery(query)
        {
            owner := ""
            domain := ""
            if (proc.GetOwner(&owner, &domain) = 0)
                return owner
        }
    }
    catch
    {
    }
    return ""
}
MyClick(ControlName := "") {
    hwnd := WinGetID("A")
    CoordMode("Mouse", "Screen")
    if (ControlName != "") {
        try {
            ControlGetPos(&x, &y, &w, &h, ControlName, "ahk_id " hwnd)
        } catch {
            ToolTip("控件 " ControlName " 未找到！")
            SetTimer(() => ToolTip(), -1500)
            return
        }
        ; 关键修正点：取“客户区”的屏幕坐标
        WinGetClientPos(&cx0, &cy0, , , "ahk_id " hwnd)
        MouseGetPos(&mx, &my)
        cx := cx0 + x + w // 2
        cy := cy0 + y + h // 2
        Sleep 30
        Click cx, cy
        Sleep 30
        if WinActive("SZ1013项目-插图文件匹配程序")
            Click mx, my
    }
    else {
        WinGetClientPos(&cx0, &cy0, &cw, &ch, "ahk_id " hwnd)
        cx := cx0 + cw // 2
        cy := cy0 + ch // 2
        Click cx, cy
    }
}
Run_ActRecorder() {
    if (undefined_A) {
        if FileExist("D:\12abc\动作记录器\ActRecorder.exe") {
            ActRecorder_pid := ProcessExist("ActRecorder.exe")
            if !ActRecorder_pid {
                ActRecorderPath := "D:\12abc\动作记录器"
                try {
                    FileDelete(ActRecorderPath . "\ActRecorder_DISCO-141_" A_UserName ".rslt")
                    FileDelete(ActRecorderPath . "\ActRecorder_DISCO-141_" A_UserName ".xml")
                    FileDelete(ActRecorderPath . "\testActRecord.txt")
                }
                Run_AsUser("D:\12abc\动作记录器\ActRecorder.exe")
            }
            Run("D:\ABC\目录链接\初始化R盘目录.bat", "D:\ABC\目录链接", "Hide")
            Sleep 1000
            clash_pid := ProcessExist("clash-verge.exe")
            if !clash_pid {
                Run("D:\program\Clash Verge\clash-verge.exe")
            }
            clew_pid := ProcessExist("clew.exe")
            if !clew_pid {
                Run('*RunAs D:\program\clew-windows-x64\clew.exe --config D:\program\clew-windows-x64\clew.json --minimized', "D:\program\clew-windows-x64")
            }
        }
        return
    }
    if (undefined_B) {
        return
    }
    Exit()
}

CloseViewersAndActivate() {
    global Proxy1, Proxy2, Proxy3, Proxy4, Proxy5, UCADtitleTemp, UCAD_title
    global unacceptable, ProxyArray, SendCount_hb := 0
    Sleep(20)
    if unacceptable
        UCAD_title := UCADtitleTemp
    else
        Exit
    if (UCAD_title != "") {
        WinActivate(UCAD_title " ahk_exe UCADinput.exe")
    }
    GroupClose("WinPhotolist", "A")
    Sleep(20)
    if (Proxy2 == "") {
        return
    }
    New_Proxy2 := "A_" . String(Proxy2) ; 强制转为字符串并加前缀避免精度丢失
    Found := false
    for index, value in ProxyArray {
        if (value = New_Proxy2) {
            Found := true
            break
        }
    }
    if (Found) {
        ShowDuplicateGUI()
    } else {
        ProxyArray.Push(New_Proxy2)
    }
    if !WinExist("录入结果 ahk_exe UCADinput.exe") && WinActive("UCAD-Lekkerland")
        Send("^z")
}
ShowDuplicateGUI() {
    global DuplicateGUI
    if IsSet(DuplicateGUI) && DuplicateGUI {
        DuplicateGUI.Destroy()
    }
    DuplicateGUI := Gui("+AlwaysOnTop -Caption +ToolWindow")
    DuplicateGUI.BackColor := "556574" ; AHK v2 颜色建议用字符串
    DuplicateGUI.SetFont("cFFFFFF s15 w700")
    DuplicateGUI.Add("Text", "Center", "已经检查到相同的票据号`n`n请检查")
    ; 简单居中显示
    DuplicateGUI.Show("Center")
    ; 4秒后自动销毁
    SetTimer(DestroyDuplicateGUI, -4000)
}
DestroyDuplicateGUI() {
    global DuplicateGUI
    if IsSet(DuplicateGUI) && DuplicateGUI {
        DuplicateGUI.Destroy()
        DuplicateGUI := unset
    }
}
Input_YorN(mode := 0) {
    winTitle := "UCAD-Lekkerland ahk_exe UCADinput.exe"
    ControlText := ControlGetText("Static7", winTitle)
    if (ControlText != "是否电子票据") {
        ToolTip("此处不填Y或者N")
        SetTimer(() => ToolTip(), -1000)
        return
    }
    focusedCtrl := ControlGetFocus(winTitle)
    FocusedClassNN := ControlGetClassNN(focusedCtrl)
    UCADinputID := WinExist(winTitle)
    if (mode = 1) {
        ; Send("{Text}Y")
        ControlSetText("Y", FocusedClassNN, "ahk_id " UCADinputID)
        return
    }
    if (mode = 2) {
        ControlSetText("N", FocusedClassNN, "ahk_id " UCADinputID)
        return
    }
}
GetCommandLineByPID(processID) {
    commandLine := ""
    for process in ComObjGet("winmgmts:").ExecQuery("Select CommandLine from Win32_Process Where ProcessId = " processID
    )
        commandLine := process.CommandLine
    return commandLine
}
ExtractSPath(commandLine) {
    if RegExMatch(commandLine, "i)/S=`"([^`"]+)`"", &match)
        return match[1]
    if RegExMatch(commandLine, "i)/S=([^\s]+)", &match)
        return match[1]
    return ""
}
EnablePageDown() {
    global isBlockPageDown
    isBlockPageDown := false
}
Static7_input(mode := 0) {
    global Proxy1, Proxy2, Proxy3, Proxy4, Proxy5, UCADtitleTemp
    KeyWait("LWin")
    KeyWait("Alt")
    KeyWait("Space")
    Thread("NoTimers", true)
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
        Openimges(0)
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
            ; WinActivate("Umi-OCR")
            ; Sleep(50)
            ; Send("{F24}")
            Run("D:\program\Umi-OCR\Umi-OCR.exe --qrcode_screenshot screen=0")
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
    static IsRunning := false
    global QRResearchFilePath, UCADtitleTemp

    if IsRunning
        return
    IsRunning := true

    try {
        Thread("NoTimers", true)
        A_Clipboard := ""

        if WinExist("FormScreen ahk_class TFormScreen")
            WinClose

        try {
            ClearHandle := FileOpen(QRResearchFilePath, "w", "UTF-8")
            ClearHandle.Write("")
            ClearHandle.Close()
        } catch {
            ShowQrToolTip("无法写入识别结果文件")
            return
        }

        try activeProcessID := WinGetPID("UCAD-Lekkerland")
        catch {
            ShowQrToolTip("未获取活动窗口进程的命令行信息")
            return
        }

        commandLine := GetCommandLineByPID(activeProcessID)
        if (commandLine = "") {
            ShowQrToolTip("未获取活动窗口进程的命令行信息")
            return
        }

        sPath := ExtractSPath(commandLine)
        if (sPath = "") {
            ShowQrToolTip("未从命令行提取 /S 路径")
            return
        }

        try {
            winTitle := WinGetTitle("UCAD-Lekkerland")
        } catch {
            return
        }

        if !RegExMatch(winTitle, "\d{20}-\d{3}_\d{4}", &match) {
            ShowQrToolTip("未在窗口标题中找到jpg文件名")
            return
        }

        UCADtitleTemp := match[0]
        ToolTip("识别文件名: " UCADtitleTemp, 20, -20)
        SetTimer(() => ToolTip(), -3000)
        jpgFileName := UCADtitleTemp ".jpg"
        fullImagePath := sPath "\" jpgFileName

        if !FileExist(fullImagePath) && RegExMatch(winTitle, "\[(\d+)\]", &bracketMatch) {
            fullImagePath := BuildIndexedImagePath(sPath, bracketMatch[1], jpgFileName)
        }

        if !FileExist(fullImagePath) {
            ShowQrToolTip("图像文件不存在: " fullImagePath)
            return
        }

        Recognized := ProcessQrImage(fullImagePath, QRResearchFilePath)
        ToolTip
        if Recognized
            ShowQrToolTip("二维码识别成功")
        else
            ShowQrToolTip("二维码识别失败")
    } finally {
        IsRunning := false
    }
}

ShowQrToolTip(Text) {
    ToolTip(Text)
    SetTimer(() => ToolTip(), -4000)
}

BuildIndexedImagePath(SPath, TaskId, FileName) {
    ParentPath := SubStr(SPath, 1, InStr(SPath, "\", false, -1) - 1)
    return ParentPath "\" TaskId "\" FileName
}

ProcessQrImage(ImagePath, TargetPath) {
    TempOutFile := A_Temp "\qr_api_" A_TickCount ".txt"
    UmiOutFile := A_Temp "\umi_qr_" A_TickCount ".txt"
    try {
        QrApiExe := A_ScriptDir "\opencv_3rdparty-wechat_qrcode\dist\qr_api\qr_api.exe"
        try {
            if !FileExist(QrApiExe)
                throw Error("找不到 qr_api.exe")
            ExitCode := RunWait('"' QrApiExe '" --input "' ImagePath '" --output "' TempOutFile '"', , "Hide")
            if (ExitCode = 0 && FileExist(TempOutFile)) {
                ResultHandle := FileOpen(TempOutFile, "r", "UTF-8")
                QRResult := Trim(ResultHandle.Read())
                ResultHandle.Close()
                if (QRResult != "") {
                    AppendQrResult(QRResult, TargetPath)
                    return true
                }
            }
        } catch {
        }

        ToolTip("qr_api 未识别，尝试 Umi-OCR")
        ; SetTimer(() => ToolTip(), -2000)
        QRResult := ReadQrWithUmi(ImagePath, UmiOutFile)
        if (QRResult != "") {
            AppendQrResult(QRResult, TargetPath)
            return true
        }

        ToolTip("Umi-OCR 未识别，尝试 QReader")
        ; SetTimer(() => ToolTip(), -1000)
        StartQReaderService()
        QRResult := ReadQrWithQReader(ImagePath)
        if (QRResult != "") {
            AppendQrResult(QRResult, TargetPath)
            return true
        }
        return false
    } finally {
        for TempPath in [TempOutFile, UmiOutFile] {
            try {
                if FileExist(TempPath)
                    FileDelete(TempPath)
            }
        }
    }
}

AppendQrResult(Text, TargetPath) {
    Text := Trim(Text, " `t`r`n")
    if (Text = "")
        return
    Handle := FileOpen(TargetPath, "a", "UTF-8")
    Handle.Write(Text "`n")
    Handle.Close()
}

ReadQrWithUmi(ImagePath, OutputPath) {
    UmiExe := "D:\program\Umi-OCR\Umi-OCR.exe"
    if !FileExist(UmiExe)
        return ""

    try {
        Deadline := A_TickCount + 5000
        if FileExist(OutputPath)
            FileDelete(OutputPath)
        Pid := Run('"' UmiExe '" --qrcode_read "' ImagePath '" --output_append "' OutputPath '"', , "Hide")

        while A_TickCount < Deadline {
            if FileExist(OutputPath) {
                try {
                    if FileGetSize(OutputPath) > 0
                        break
                }
            }
            Sleep(100)
        }

        if (Pid && ProcessExist(Pid))
            try ProcessClose(Pid)
        if WinExist("Umi-OCR.exe - 应用程序错误")
            try WinClose("Umi-OCR.exe - 应用程序错误")
        if !FileExist(OutputPath) || FileGetSize(OutputPath) = 0
            return ""

        OutputHandle := FileOpen(OutputPath, "r", "UTF-8")
        Text := Trim(OutputHandle.Read(), " `t`r`n")
        OutputHandle.Close()
        if (Text = "" || Text = "No code in image." || SubStr(Text, 1, 7) = "[Error]" || SubStr(Text, 1, 9) = "[Message]")
            return ""
        return Text
    } catch {
        return ""
    }
}

ReadQrWithQReader(ImagePath) {
    global QReaderServiceBaseURL
    if (QReaderServiceBaseURL = "")
        return ""
    try {
        Request := ComObject("WinHttp.WinHttpRequest.5.1")
        Request.Open("POST", QReaderServiceBaseURL "/recognize", false)
        Request.SetTimeouts(200, 500, 1000, 20000)
        Request.SetRequestHeader("Content-Type", "text/plain; charset=utf-8")
        Request.SetRequestHeader("Accept", "text/plain")
        Request.Send(ImagePath)
        if (Request.Status != 200)
            return ""
        return Trim(Request.ResponseText, " `t`r`n")
    } catch {
        return ""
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
AlignExplorerByTaskbar() {
    ; 1. 查找目标文件资源管理器窗口，不存在则直接退出
    explorerHwnd := WinExist("ahk_class CabinetWClass")
    if !explorerHwnd {
        Exit
    }
    CoordMode "Mouse", "Window"

    ; 2. 固定目标窗口尺寸
    targetWidth := 1106
    targetHeight := 878

    ; 3. 查找 Windows 任务栏窗口，不存在则退出
    taskbarHwnd := WinExist("ahk_class Shell_TrayWnd")
    if !taskbarHwnd {
        Exit
    }

    ; 获取任务栏当前位置与尺寸（可能抛出 TargetError）
    try {
        WinGetPos(&taskbarX, &taskbarY, &taskbarWidth, &taskbarHeight, taskbarHwnd)
    } catch {
        Exit
    }

    ; 4. 动态计算目标窗口坐标
    ; X 坐标：窗口右边缘与主显示器右边缘对齐
    targetX := A_ScreenWidth - targetWidth
    ; Y 坐标：窗口下边缘与任务栏上边缘（taskbarY）对齐
    targetY := taskbarY - targetHeight

    ; 5. 若窗口处于最小化或最大化状态，先恢复后再调整尺寸和位置
    try {
        if (WinGetMinMax(explorerHwnd) != 0) {
            WinRestore(explorerHwnd)
        }
        WinMove(targetX, targetY, targetWidth, targetHeight, explorerHwnd)
    } catch {
        Exit
    }
}