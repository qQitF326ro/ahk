CheckDataListView() {
    static WindowStats := Map()
    static IsWarningShowing := false
    global g_pidNoWinCount
    if !ProcessExist("Datum_Android.exe") {
        WindowStats := Map()
        return
    }
    DetectHiddenWindows(1)
    Try {
        ClassName := WinGetClass("登录用户 ahk_exe Datum_Android.exe")
    } Catch {
        Exit
    }
    If (ClassName = "WindowsForms10.SysListView32.app.0.30495d1_r8_ad14") {
        ClassNN := "WindowsForms10.SysListView32.app.0.30495d1_r8_ad14"
    }
    if (ClassName = "WindowsForms10.Window.8.app.0.33c0d9d") {
        ClassNN := "WindowsForms10.SysListView32.app.0.33c0d9d4"
    }
    
    aIDList := WinGetList("登录用户 ahk_exe Datum_Android.exe")
    for this_hwnd in aIDList {
        if !WindowStats.Has(this_hwnd)
            WindowStats[this_hwnd] := 0
        try {
            outText := Trim(ListViewGetContent("", ClassNN, "ahk_id " this_hwnd))
        } catch {
            outText := ""
        }
        if (outText != "") {
            WindowStats[this_hwnd] += 1
        } else {
            WindowStats[this_hwnd] := 0
        }
        if (WindowStats[this_hwnd] >= 5) { ; 次数
            if (!IsWarningShowing) {
                IsWarningShowing := true
                ; 关键：传引用
                ShowWarning(this_hwnd, &IsWarningShowing)
                WindowStats[this_hwnd] := 0
            }
        }
    }
    ; 清理关闭窗口
    tempKeys := []
    for hwnd, count in WindowStats {
        if !WinExist("ahk_id " hwnd)
            tempKeys.Push(hwnd)
    }
    for hwnd in tempKeys
        WindowStats.Delete(hwnd)
    DetectHiddenWindows 1
    ; 需要检查的进程
    processList := [
        "CLICImgCheck.exe",
        "UCADinput.exe"
    ]
    ; 当前扫描到的 PID
    currentPIDs := Map()
    for exeName in processList
    {
        ; 获取该进程的所有窗口
        hwndList := WinGetList("ahk_exe " exeName)
        ; PID -> 是否有窗口
        pidHasWindow := Map()
        ; 获取该进程所有 PID
        query := "SELECT ProcessId FROM Win32_Process WHERE Name='" exeName "'"
        for proc in ComObjGet("winmgmts:").ExecQuery(query)
        {
            pid := proc.ProcessId
            ; 使用 进程名|PID 作为唯一键
            key := exeName "|" pid
            currentPIDs[key] := {
                pid: pid,
                exe: exeName
            }
            pidHasWindow[pid] := false
        }
        ; 标记有窗口的 PID
        for hwnd in hwndList
        {
            try pid := WinGetPID(hwnd)
            catch
                continue
            if pidHasWindow.Has(pid)
                pidHasWindow[pid] := true
        }
        ; 检查状态
        for pid, hasWindow in pidHasWindow
        {
            key := exeName "|" pid
            if hasWindow
            {
                g_pidNoWinCount[key] := 0
                continue
            }
            ; 无窗口
            if !g_pidNoWinCount.Has(key)
                g_pidNoWinCount[key] := 0
            g_pidNoWinCount[key]++
            ; 连续3次无窗口
            if (g_pidNoWinCount[key] >= 3)
            {
                try
                {
                    procUser := GetProcessUser(pid)
                    if (procUser = A_UserName) {
                        ProcessClose(pid)
                        ToolTip "已关闭残留进程:`n"
                            . exeName
                            . "`nPID: "
                            . pid
                        SetTimer(() => ToolTip(), -5000)
                    }
                }
                catch
                {
                }
                g_pidNoWinCount.Delete(key)
            }
        }
    }
    ; 清理已经不存在的 PID
    for key, _ in g_pidNoWinCount.Clone()
    {
        if !currentPIDs.Has(key)
            g_pidNoWinCount.Delete(key)
    }
}
ShowWarning(targetHwnd, &IsWarningShowing) {
    DetectHiddenWindows(true)
    MyGui := Gui("+AlwaysOnTop +ToolWindow -Caption +LastFound")
    MyGui.BackColor := "70ACDB"
    MyGui.SetFont("s15 bold", "Verdana")
    MyGui.Add("Text", "c000000 Center Section"
        , "有数据完成但未提交`n`n尝试手动提交数据。")
    MyGui.Title := "点通机器人信息提示"
    MyGui.Show("xCenter y100 NoActivate")
    if WinExist("ahk_id " targetHwnd) {
        ; WinActivate("ahk_id " targetHwnd)
        DetectHiddenWindows(1)
        ClassName := WinGetTitle("登录用户 ahk_exe Datum_Android.exe")
        If (ClassName = "WindowsForms10.SysListView32.app.0.30495d1_r8_ad14") {
            ClassNN := "WindowsForms10.SysListView32.app.0.30495d1_r8_ad14"
        }
        if (ClassName = "WindowsForms10.Window.8.app.0.33c0d9d") {
            ClassNN := "WindowsForms10.SysListView32.app.0.33c0d9d4"
        }
        SetControlDelay 10
        ControlClick ClassNN, "ahk_id " targetHwnd, , "Right", , "X10 Y30"
        Sleep(50)
        NewWindow := WinWait(ClassNN, , 2)
        If (NewWindow != 0) {
            Sleep(75)
            ControlClick
        } else {
            ToolTip "点击失败"
            SetTimer(() => ToolTip(), -2000)
        }
    } else {
        ToolTip("目标窗口已关闭")
    }
    SetTimer(() => ToolTip(), -1000)
    SetTimer(() => MyGui.Destroy(), -3000)
    ; 🔥 关键：释放锁
    IsWarningShowing := false
}

