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
GetExplorerPath() {
    for window in ComObject("Shell.Application").Windows {
        if (window.hwnd == WinExist("A")) {
            path := window.Document.Folder.Self.Path
            return path
        }
    }
    return ""
}
ActiveWinClassContains(Text) {
    hwnd := WinActive("A")
    return hwnd && InStr(WinGetClass(hwnd), Text, false)
}
ClashTun(check) {
    check := "192.168.31." . check
    for ip in SysGetIPAddresses() {
        if (ip = check)
            return true
    }
    return false
}
clash(mode := 0) {
    global unacceptable
    if (unacceptable && InStr(A_ScriptDir, "ahk")) {
        return true
    }
    BlockInput(0)
    Exit()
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
    global unacceptable
    if (unacceptable) {
        if FileExist("D:\12abc\动作记录器\ActRecorder.exe") {
            ActRecorder_pid := ProcessExist("ActRecorder.exe")
            if ActRecorder_pid {
                return
            } else {
                ; ActRecorderPath := "C:\Program Files\动作记录器"
                ActRecorderPath := "D:\12abc\动作记录器"
                try {
                    FileDelete(ActRecorderPath . "\ActRecorder_DISCO-141_" A_UserName ".rslt")
                    FileDelete(ActRecorderPath . "\ActRecorder_DISCO-141_" A_UserName ".xml")
                    FileDelete(ActRecorderPath . "\testActRecord.txt")
                    ; DirDelete(A_AppData "\2345Pic\cache", 1)
                    ; DirDelete("C:\Users\" A_UserName "\AppData\Local\ACD Systems", 1)
                }
                Run_AsUser("D:\12abc\动作记录器\ActRecorder.exe")
                ; Run(ActRecorderPath . "\ActRecorder.exe", "C:\Program Files\动作记录器")
            }
        }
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
    ControlText := ControlGetText("Static7", "A")
    if (ControlText != "是否电子票据") {
        ToolTip("此处不填Y或者N")
        SetTimer(() => ToolTip(), -1000)
        return
    }
    if (mode = 1) {
        Send("{Text}Y")
        return
    }
    if (mode = 2) {
        Send("{Text}N")
        return
    }
}
GetCommandLineByPID(processID) {
    global commandLine := ""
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
