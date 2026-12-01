; --- 常量定义 ---
EVENT_SYSTEM_FOREGROUND := 0x0003  ; 窗口激活
EVENT_OBJECT_SHOW := 0x8002
OBJID_WINDOW := 0
INDEXID_CONTAINER := 0
; 窗口销毁事件
EVENT_OBJECT_DESTROY := 0x8001
; 目标聊天窗口
ChatWin := "ahk_class SkinDialog ahk_exe ShiYeLine.exe"
; 保存最近一次稳定的 Z 序，顺序为从前到后
ZOrderBeforeDestroy := WinGetList()
; 当前及上一个前台窗口
CurrentForegroundHwnd := WinExist("A")
PreviousForegroundHwnd := 0
; 待恢复窗口及对应的销毁窗口
PendingRestoreHwnd := 0
PendingClosingHwnd := 0
; 注册销毁事件钩子
hookDestroy := WinEventHook(
    HandleWinEvent,
    EVENT_OBJECT_DESTROY,
    EVENT_OBJECT_DESTROY
)
; --- 设置 Hook ---
; 监听显示事件 (0x8002) 和 激活事件 (0x0003)
hookShow := WinEventHook(HandleWinEvent, EVENT_OBJECT_SHOW, EVENT_OBJECT_SHOW)
hookActive := WinEventHook(HandleWinEvent, EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND)
global ManagedManualin := CreateProcessTimer(ManualinTimer, 
    () => ProcessExist("manualin1.exe") || ProcessExist("manualin2.exe")
)
global ManagedModifyWord := CreateProcessTimer(ModifyWordTimer, 
    () => ProcessExist("modifyword1.exe") || ProcessExist("modifyword2.exe")
)
global ManagedBox06 := CreateProcessTimer(CheckBox06, 
    () => ProcessExist("box06_f.exe")
)
global ManagedBookSetInfo := CreateProcessTimer(CheckImageClass, 
    () => ProcessExist("imageclass.exe")
)
SetTimer(StartQReaderService, -1000)
SetTimer(CheckUCADInput, 0)
SetTimer(CheckInputMethod, 0)
SetTimer(CheckDataListView, 0)
SetTimer(TimerController, 2000)
SetTimer(ManualinTimer, 0)

; 创建一次 GUI，后续每次剪贴板变化只更新内容并重新显示。
ClipboardUi := CreateClipboardUi()

; 注册监听。回调函数只接收一个参数：DataType。
; 0 = 剪贴板为空，1 = 文本，2 = 非文本数据。
OnClipboardChange(ClipboardChanged)


StartQReaderService() {
    global QReaderServicePort, QReaderServiceBaseURL, QReaderServiceExe
    if !FileExist(QReaderServiceExe)
        return
    ExistingPort := ReadQReaderServicePort()
    if (ExistingPort > 0) {
        QReaderServicePort := ExistingPort
        QReaderServiceBaseURL := "http://127.0.0.1:" ExistingPort
        if TestQReaderServiceHealth()
            return
    }
    loop 3 {
        Port := FindFreeQReaderPort()
        if !Port
            break
        QReaderServicePort := Port
        QReaderServiceBaseURL := "http://127.0.0.1:" Port
        SplitPath(QReaderServiceExe, , &ServiceDir)
        try {
            If WinExist("UCAD-Lekkerland ahk_exe UCADinput.exe") {
                Run('"' QReaderServiceExe '" start --host 127.0.0.1 --port ' Port, ServiceDir, "Hide")
            }
        } 
        catch
            continue
        if WaitQReaderServiceReady(20000)
            return
    }
    QReaderServicePort := 0
    QReaderServiceBaseURL := ""
}

TestPortInUse(Port) {
    Command := A_ComSpec ' /d /c "netstat -ano -p TCP | findstr /R /C:":' Port ' " >nul 2>nul"'
    return RunWait(Command, , "Hide") = 0
}

FindFreeQReaderPort() {
    loop 200 {
        Port := Random(1025, 65535)
        if !TestPortInUse(Port)
            return Port
    }
    return 0
}

ReadQReaderServicePort() {
    global QReaderServiceExe
    SplitPath(QReaderServiceExe, , &ServiceDir)
    PortFile := ServiceDir "\qreader_service.port"
    if !FileExist(PortFile)
        return 0
    try {
        Handle := FileOpen(PortFile, "r", "UTF-8")
        Text := Trim(Handle.Read())
        Handle.Close()
        if RegExMatch(Text, "^\d+$") {
            Port := Integer(Text)
            if (Port >= 1025 && Port <= 65535)
                return Port
        }
    }
    return 0
}

TestQReaderServiceHealth() {
    global QReaderServiceBaseURL
    if (QReaderServiceBaseURL = "")
        return false
    try {
        Request := ComObject("WinHttp.WinHttpRequest.5.1")
        Request.Open("GET", QReaderServiceBaseURL "/health", false)
        Request.SetTimeouts(100, 100, 500, 1000)
        Request.Send()
        if (Request.Status = 200 && RegExMatch(Request.ResponseText, '"service"\s*:\s*"qreader"'))
            return true
        return false
    } catch {
        return false
    }
}

WaitQReaderServiceReady(TimeoutMs := 20000) {
    Deadline := A_TickCount + TimeoutMs
    while (A_TickCount < Deadline) {
        if TestQReaderServiceHealth()
            return true
        Sleep(250)
    }
    return false
}

TimerController() {
    global ScriptPaused
    if (A_TimeIdle >= 60000) {
        if (!ScriptPaused) {
            SetTimer(CheckInputMethod, 0)
            SetTimer(CheckDataListView, 0)
            SetTimer(CheckUCADInput, 0)
            SetTimer(ManagedManualin, 0)
            SetTimer(ManagedBox06, 0)
            SetTimer(ManagedModifyWord, 0)
            SetTimer(ManagedBookSetInfo, 0)
            ScriptPaused := true
            ToolTip("定时器功能暂停运行。")
            SetTimer(() => ToolTip(), -1000)
        }
    } else {
        if (ScriptPaused) {
            SetTimer(CheckDataListView, 10000)
            SetTimer(CheckUCADInput, 500)
            SetTimer(CheckInputMethod, 250)
            SetTimer(ManagedManualin, 250)
            SetTimer(ManagedModifyWord, 250)
            SetTimer(ManagedBox06, 250)
            SetTimer(ManagedBookSetInfo, 500)
            ScriptPaused := false
            ToolTip("定时器功能恢复运行。")
            SetTimer(() => ToolTip(), -1000)
        }
    }
}

; ==================== 通用管理器定义 ====================
CreateProcessTimer(TargetTimerFunc, ProcessCheckFunc) {
    static ActivePeriod   := 250   ; 活跃期检测间隔
    static IdlePeriod     := 2000  ; 空闲期检测间隔
    static BufferDuration := 60000 ; 缓冲时间（1分钟）
    
    static StateMap := Map() ; 用于记录每个定时器的缓冲截止时间
    StateMap.Default := 0
    ; 返回一个闭包函数，供 SetTimer 实际调用
    return TimerWrapper
    
    TimerWrapper() {
        if ProcessCheckFunc() {
            StateMap[TargetTimerFunc] := A_TickCount + BufferDuration ; 刷新/重置缓冲截止时间
            SetTimer(TimerWrapper, ActivePeriod)
            TargetTimerFunc() ; 执行核心业务逻辑
        } else {
            if (A_TickCount < StateMap[TargetTimerFunc]) {
                SetTimer(TimerWrapper, ActivePeriod) ; 处于缓冲期内，保持高频执行
                TargetTimerFunc()
            } else {
                SetTimer(TimerWrapper, IdlePeriod)   ; 缓冲期结束且无进程，进入降频省电模式
            }
        }
    }
}
CheckInputMethod() {
    ; 使用 Static 变量代替 Global，仅在此函数内部记忆状态
    static lastHwnd := 0            ; 记录上一次的窗口句柄
    static hasExecuted := 0         ; 记录当前窗口是否已经执行过初始化设置 (0:未执行, 1:已执行)
    static lastExplorerState := -1  ; 资源管理器专用状态 (-1:重置, 0:浏览, 1:编辑)
    CustomActions()
    CheckWindowCondition()
    try {
        if WinActive("Photoshop ahk_exe Photoshop.exe") {
            OutputText := ControlGetText("Static2")
            if (OutputText = "无法完成请求，因为它不是所指类型的文档。") {
                PostMessage(0x00F5, 0, 0, "Button1")
            }
        }
    }
    if WinActive("保存更改 ahk_exe ACDSee10.exe") {
        Try PostMessage(0x00F5, 0, 0, "Button1")
    }
    if WinActive("UCAD-Lekkerland ahk_exe UCADinput.exe") {
        OutputVar := ""
        try OutputVar := ControlGetText("Edit5", "UCAD-Lekkerland")
        if (OutputVar = "NeedNoInput") {
            Try ControlSetText("", "Edit5", "UCAD-Lekkerland")
        }
        try OutputVar := ControlGetText("Edit6", "UCAD-Lekkerland")
        if (OutputVar = "NeedNoInput") {
            Try ControlSetText("", "Edit6", "UCAD-Lekkerland")
        }
    }
    if WinActive("Microsoft Visual C++ Debug Library ahk_class #32770") {
        Sleep 50
        btnHwnd := ControlGetHwnd("忽略")
        PostMessage 0x201, 1, 0, btnHwnd ; WM_LBUTTONDOWN
        PostMessage 0x202, 0, 0, btnHwnd ; WM_LBUTTONUP
        if WinWaitActive("Microsoft Visual C++ Runtime Library ahk_class #32770", , 1) {
            btnHwnd := ""
            Try {
                btnHwnd := ControlGetHwnd("确定")
                PostMessage 0x201, 1, 0, btnHwnd ; WM_LBUTTONDOWN
                PostMessage 0x202, 0, 0, btnHwnd ; WM_LBUTTONUP
            }
        }
    }
    hwnd := WinExist("A")
    if (!hwnd)
        return
    if WinActive("跳改 ahk_exe ucadinput.exe") {
        exit
    }
    if WinActive("ahk_group AlwaysEnglishWindow") {
        SetInputMethod(0)       ; 英文
        SetCapsLockState("Off")
        lastHwnd := hwnd        ; 更新句柄，避免切回其他窗口时逻辑错乱
        return
    }
    if (hwnd != lastHwnd) {
        lastHwnd := hwnd
        hasExecuted := 0   ; ⭐ 窗口变化，允许执行一次
    }
    if (!hasExecuted) {
        if WinActive("SendError ahk_exe CLICImgCheck.exe") {
            MyClick("Edit1")
            ControlFocus("Edit1", "A")
            Sleep(10)
            SetInputMethod(1)
            SetCapsLockState("Off")
        }
        else if WinActive("代码查询 ahk_exe UCADinput.exe") {
            SetInputMethod(1)
            Try ControlFocus("Edit1", "代码查询")
            SetCapsLockState("Off")
        }
        else if (WinActive("Visual Studio Code") || WinActive("ahk_class AcrobatSDIWindow")
            || WinActive("运行 ahk_exe explorer.exe")) {
            SetInputMethod(0)
            SetCapsLockState("Off")
        }
        else if WinActive("动作 ahk_class PSFloatC") {
            SetInputMethod(1)
            SetCapsLockState("Off")
        }
        else if WinActive("jpg ahk_class TkTopLevel") {
            Sleep(500)
            Send "^."
            SetCapsLockState("Off")
        }
        else {
            SetInputMethod(1)
            SetCapsLockState("Off")
        }
        hasExecuted := 1   ; ⭐ 标记：已执行
    }
}
; --- 辅助函数：切换输入法 (保持不变) ---
SetInputMethod(mode) {
    hwnd := WinActive("A")
    if (!hwnd)
        return
    imeWnd := DllCall("imm32\ImmGetDefaultIMEWnd", "UInt", hwnd)
    if (!imeWnd)
        return
    currentImeStatus := DllCall("SendMessage", "UInt", imeWnd, "UInt", 0x283, "UInt", 0x005, "UInt", 0)
    if (currentImeStatus != mode) {
        DllCall("SendMessage", "UInt", imeWnd, "UInt", 0x283, "UInt", 0x006, "UInt", mode)
    }
}
CustomActions() {
    hwnd := WinExist("ahk_exe Datum_Android.exe ahk_class #32770")
    if !hwnd
        return
    for item in [{ ctrl: "Static1", key: "回收" }, { ctrl: "Static2", key: "确实要手工提交" }
    ] {
        try text := ControlGetText(item.ctrl, hwnd)
        catch
            continue
        if InStr(text, item.key) {
            PostMessage(0x00F5, 0, 0, "Button1", hwnd)
            break
        }
    }
}

HandleWinEvent(
    hWinEventHook, event, hwnd,
    idObject, idChild, idEventThread, dwmsEventTime
) {
    global EVENT_OBJECT_DESTROY
    global CurrentForegroundHwnd, PreviousForegroundHwnd

    ; 只处理窗口自身，不处理子对象
    if (idObject != 0 || idChild != 0 || hwnd = 0)
        return

    ; 必须先处理销毁事件。
    ; 此时 hwnd 可能已经无效，不可先做 IsWindow 检查。
    if (event = EVENT_OBJECT_DESTROY) {
        HandleWindowDestroy(hwnd)
        return
    }

    ; 其他事件仍然只处理顶级窗口
    if DllCall("GetAncestor", "Ptr", hwnd, "UInt", 2) != hwnd
        return

    if !DllCall("IsWindow", "Ptr", hwnd, "Int")
        return

    ; 窗口显示事件
    if (event = 0x8002) {
        ; 窗口显示后延迟刷新 Z 序
        SetTimer(RefreshZOrderSnapshot, -150)

        ; 保留原有的按 hwnd 去重逻辑
        static pending := Map()

        if pending.Has(hwnd)
            return

        pending[hwnd] := true

        SetTimer(() => (
            pending.Delete(hwnd),
            CheckNewWindow(hwnd)
        ), -50)
    }

    ; 前台窗口变化：
    ; 保存前后窗口关系，延迟刷新 Z 序，
    ; 避免立即覆盖窗口关闭前的缓存。
    if (event = 0x0003) {
        PreviousForegroundHwnd := CurrentForegroundHwnd
        CurrentForegroundHwnd := hwnd

        SetTimer(RefreshZOrderSnapshot, -150)
    }
    If !(undefined_A)
        Exit
    ; --- 逻辑 2: 处理窗口激活 ---
    if (event == 0x0003) {
        if !WinExist("ahk_id " hwnd)
            return
        try {
            procName := WinGetProcessName("ahk_id " hwnd)
            winTitle := WinGetTitle("ahk_id " hwnd)
        } catch {
            return
        }
        if ((InStr(winTitle, "灰色") && procName = "Photoshop.exe")
            || procName = "UCADinput.exe") {
            global LastContextHwnd := hwnd
        }
    }
}
; 专门用于新窗口创建后的检测函数
CheckNewWindow(hwnd) {
    global ProcessedHwnd
    if !WinExist("ahk_id " hwnd)
        return
    ; 同一个窗口句柄只处理一次
    if ProcessedHwnd.Has(hwnd)
        return
    ProcessedHwnd[hwnd] := true
    ; 原有关闭名单逻辑保持不变
    if WinExist("ahk_group WinCloselist ahk_id " hwnd) {
        WinClose("ahk_id " hwnd)
        return
    }

    ; 不在关闭名单中，继续判断是否需要置底
    ProcessNewWindowLogic(hwnd)
}

ProcessNewWindowLogic(targetHwnd) {
    global LastContextHwnd, PosX, PosY, ProcessedMovePid

    Sleep(-1)

    ; 检查原上下文窗口是否存在
    if (!LastContextHwnd || !WinExist("ahk_id " LastContextHwnd))
        return

    ; WinTitle 是目标窗口的精确句柄匹配条件
    ctxWinTitle := "ahk_id " LastContextHwnd
    WinTitle := "ahk_id " targetHwnd

    ; 获取上下文窗口与新窗口的信息，包括 PID
    try {
        ctxProcName := WinGetProcessName(ctxWinTitle)
        ctxTitle := WinGetTitle(ctxWinTitle)
        ctxPid := WinGetPID(ctxWinTitle)

        newProcName := WinGetProcessName(WinTitle)
        newTitle := WinGetTitle(WinTitle)
        newPid := WinGetPID(WinTitle)
    } catch {
        return
    }

    shouldSendToBottom := false

    ; 默认按 PID 去重
    usePidDedup := true

    ; ==================================================
    ; 情况 A：上下文窗口是标题包含“灰色”的 Photoshop
    ; ==================================================
    if (ctxProcName = "Photoshop.exe" && InStr(ctxTitle, "灰色")) {
        if (
            newProcName = "UCADinput.exe"
            || newProcName = "CLICImgFix.exe"
            || newProcName = "datum003.exe"
            || newProcName = "CLICImgCheck.exe"
        ) {
            shouldSendToBottom := true
        }
    }

    ; ==================================================
    ; 情况 B：上下文窗口是 UCADinput.exe
    ; ==================================================
    else if (ctxProcName = "UCADinput.exe") {

        ; B1：指定的三个进程直接置底
        if (
            newProcName = "CLICImgFix.exe"
            || newProcName = "datum003.exe"
            || newProcName = "CLICImgCheck.exe"
        ) {
            shouldSendToBottom := true
        }

        ; B2：处理 UCAD-Lekkerland 多窗口
        else if (
            newProcName = "UCADinput.exe"
            && InStr(newTitle, "UCAD-Lekkerland")
        ) {
            aList := WinGetList("UCAD-Lekkerland ahk_exe UCADinput.exe")

            if (aList.Length > 1) {
                shouldSendToBottom := true

                ; 特殊规则：同一 PID 可以有多个有效目标窗口。
                ; 这里依靠 ProcessedHwnd 去重，不按 PID 阻止。
                usePidDedup := false
            }
        }
    }

    ; 不符合任何置底条件
    if !shouldSendToBottom
        return

    ; ==================================================
    ; 普通规则：同一个 PID 只执行一次置底
    ; ==================================================
    if usePidDedup {
        if ProcessedMovePid.Has(newPid) {
            ; 已处理过同一进程，忽略后续提示窗口
            if (ProcessedMovePid[newPid] = newProcName)
                return

            ; PID 已被其他进程复用，清除旧记录
            ProcessedMovePid.Delete(newPid)
        }

        ; 先登记，避免 Sleep 期间其他事件重复触发
        ProcessedMovePid[newPid] := newProcName
    }

    ; 等待新窗口完成渲染
    Sleep(400)

    ; 再次确认 HWND 仍对应原来的 PID
    try {
        if (
            !WinExist(WinTitle)
            || WinGetPID(WinTitle) != newPid
        ) {
            if usePidDedup
                ProcessedMovePid.Delete(newPid)
            return
        }

        ; 置于 Z 序底部
        WinMoveBottom(WinTitle)

    } catch {
        ; 置底失败时释放 PID 记录，以便后续重试
        if (usePidDedup && ProcessedMovePid.Has(newPid))
            ProcessedMovePid.Delete(newPid)

        return
    }

    ; 重新激活原上下文窗口
    try {
        if (
            WinExist(ctxWinTitle)
            && WinGetPID(ctxWinTitle) = ctxPid
        ) {
            WinActivate(ctxWinTitle)
        }
    }
    ; 原有的可选点击逻辑
    if (IsSet(PosX) && IsSet(PosY))
        CoordMode "Mouse", "Screen"
        Sleep(200)
        Click(PosX, PosY)
}
; 刷新顶级窗口 Z 序
RefreshZOrderSnapshot() {
    global ZOrderBeforeDestroy

    try {
        ZOrderBeforeDestroy := WinGetList()
    }
}


; 判断 hwnd 是否存在于指定数组
ArrayContainsHwnd(arr, targetHwnd) {
    for hwnd in arr {
        if (hwnd = targetHwnd)
            return true
    }

    return false
}


; 收到窗口销毁事件时执行
HandleWindowDestroy(hwnd) {
    global ZOrderBeforeDestroy
    global CurrentForegroundHwnd, PreviousForegroundHwnd
    global PendingRestoreHwnd, PendingClosingHwnd

    ; 只处理缓存过的顶级窗口
    if !ArrayContainsHwnd(ZOrderBeforeDestroy, hwnd)
        return
    try {
        If (WinGetClass(hwnd) = "SkinDialog")
            return
    }
    ; 只关注当前或刚刚处于前台的窗口
    ; 兼容前台切换事件先于销毁事件到达的情况
    if (hwnd != CurrentForegroundHwnd
        && hwnd != PreviousForegroundHwnd)
        return

    ; 找出关闭窗口在旧 Z 序之后的第一个合适窗口
    targetHwnd := FindNextZOrderWindow(hwnd)

    if !targetHwnd
        return

    PendingClosingHwnd := hwnd
    PendingRestoreHwnd := targetHwnd

    ; 等待 Windows 完成窗口销毁和前台切换
    SetTimer(RestoreAfterDestroy, -100)
}


; 在关闭窗口的旧 Z 序中查找下一个可用窗口
FindNextZOrderWindow(closingHwnd) {
    global ZOrderBeforeDestroy

    closingIndex := 0

    for i, hwnd in ZOrderBeforeDestroy {
        if (hwnd = closingHwnd) {
            closingIndex := i
            break
        }
    }

    if !closingIndex
        return 0

    ; 从被关闭窗口后方开始查找
    for i, hwnd in ZOrderBeforeDestroy {
        if (i <= closingIndex)
            continue

        if IsReplacementWindow(hwnd, closingHwnd)
            return hwnd
    }

    return 0
}


; 判断窗口能否作为恢复目标
IsReplacementWindow(hwnd, closingHwnd) {
    global ChatWin

    if (!hwnd || hwnd = closingHwnd)
        return false

    if !DllCall("IsWindow", "Ptr", hwnd, "Int")
        return false

    if !DllCall("IsWindowVisible", "Ptr", hwnd, "Int")
        return false

    try {
        ; 排除最小化窗口
        if (WinGetMinMax("ahk_id " hwnd) = -1)
            return false

        ; 排除 ShiYeLine.exe 的主窗口和聊天窗口
        if (StrLower(WinGetProcessName("ahk_id " hwnd))
            = "shiyeline.exe")
            return false

        ; 再次排除目标聊天窗口
        if (WinExist(ChatWin) = hwnd)
            return false
    } catch {
        return false
    }

    return true
}


; 延迟恢复前台窗口
RestoreAfterDestroy() {
    global ChatWin
    global PendingRestoreHwnd, PendingClosingHwnd

    targetHwnd := PendingRestoreHwnd
    closingHwnd := PendingClosingHwnd

    PendingRestoreHwnd := 0
    PendingClosingHwnd := 0

    if !targetHwnd
        return

    ; Windows 已经正确切换到其他窗口时不做干预
    if !WinActive(ChatWin)
        return

    ; 原定目标可能在等待期间也被关闭
    if !IsReplacementWindow(targetHwnd, closingHwnd)
        targetHwnd := FindNextZOrderWindow(closingHwnd)

    if !targetHwnd
        return

    try {
        WinActivate("ahk_id " targetHwnd)
    }
}

; WinEventHook 类封装
class WinEventHook {
    __New(callback, eventMin?, eventMax?, winTitle := 0, PID := 0, skipOwnProcess := false) {
        if !HasMethod(callback)
            throw ValueError("The callback argument must be a function", -1)
        if !IsSet(eventMin)
            eventMin := 0x00000001, eventMax := IsSet(eventMax) ? eventMax : 0x7fffffff
        else if !IsSet(eventMax)
            eventMax := eventMin
        this.callback := callback, this.winTitle := winTitle, this.flags := skipOwnProcess ? 2 : 0, this.eventMin := eventMin, this.eventMax := eventMax, this.threadId := 0
        if winTitle != 0 {
            if !(this.winTitle := WinExist(winTitle))
                throw TargetError("Window not found", -1)
            this.threadId := DllCall("GetWindowThreadProcessId", "Ptr", this.winTitle, "UInt*", &PID)
        }
        this.pCallback := CallbackCreate(callback, "C", 7)
        this.hHook := DllCall("SetWinEventHook", "UInt", eventMin, "UInt", eventMax, "Ptr", 0, "Ptr", this.pCallback, "UInt", this.PID := PID, "UInt", this.threadId, "UInt", this.flags)
    }
    Stop() => this.__Delete()
    __Delete() {
        if (this.pCallback)
            DllCall("UnhookWinEvent", "Ptr", this.hHook), CallbackFree(this.pCallback), this.hHook := 0, this.pCallback := 0
    }
}
; ==================== 鼠标准星（mouse_crosshair_x64.exe） ====================
; 准星程序路径与进程名集中定义，供 CheckWindowCondition() 与 Ctrl+Alt+Win+E 热键共用。
global CrosshairExePath := A_ScriptDir "\includes\mouse_crosshair_x64.exe"
global CrosshairExeName := "mouse_crosshair_x64.exe"
; 手动关闭标记：仅在目标窗口内由热键置位，离开目标窗口时自动复位。
global CrosshairManualOff := false

; 启动准星程序：成功返回 true；路径不存在或启动失败返回 false，不抛异常。
StartCrosshairProcess() {
    global CrosshairExePath
    if !FileExist(CrosshairExePath)
        return false
    SplitPath(CrosshairExePath, , &ExeDir)
    try {
        Run('"' CrosshairExePath '"', ExeDir)
        return true
    } catch {
        return false
    }
}

; 只关闭准星进程本身，不影响其他进程或其他窗口。
StopCrosshairProcess() {
    global CrosshairExeName
    try {
        if ProcessExist(CrosshairExeName)
            ProcessClose(CrosshairExeName)
    }
}

; 根据当前活动窗口自动管理准星：
; 属于 CrosshairTargets 时确保运行，否则只关闭准星进程。
CheckWindowCondition() {
    global CrosshairExeName, CrosshairManualOff
    ; 启动后 2 秒内不重复启动，避免准星程序自行退出时被高频拉起
    static LastStartTick := 0

    ; 组未定义或为空时 WinActive 返回 0，视为“当前不是目标窗口”
    try
        IsTargetWindow := WinActive("ahk_group CrosshairTargets") ? true : false
    catch
        return

    if IsTargetWindow {
        ; 热键手动关闭后，停留在目标窗口期间保持关闭
        if CrosshairManualOff
            return
        if ProcessExist(CrosshairExeName)
            return
        if (A_TickCount - LastStartTick < 2000)
            return
        LastStartTick := A_TickCount
        StartCrosshairProcess()
        return
    }

    ; 非目标窗口：复位手动关闭标记，下次进入目标窗口时恢复自动启动
    CrosshairManualOff := false
    if ProcessExist(CrosshairExeName)
        StopCrosshairProcess()
}

ClipboardChanged(DataType) {
    switch DataType {
        case 0:
            ShowClipboardTip("剪贴板已清空。")

        case 1:
            try {
                text := A_Clipboard
                ShowClipboardTip(text = "" ? "（文本内容为空）" : text)
            } catch Error as err {
                ShowClipboardTip("读取剪贴板文本失败：`n" err.Message)
            }

        case 2:
            ; 文件列表不通过 A_Clipboard 提供，需要尝试读取 CF_HDROP。
            filePaths := GetClipboardFilePaths()
            if (filePaths != "") {
                ShowClipboardTip(filePaths)
            } else {
                ShowClipboardTip("检测到非文本数据。")
            }

        default:
            ShowClipboardTip("检测到未知剪贴板类型：" DataType)
    }
}

CreateClipboardUi() {
    clipboardGui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000020")
    clipboardGui.Title := "ClipboardChangeDemo"
    clipboardGui.BackColor := "3C3C3C"

    clipboardGui.SetFont("s10 bold cFFFFFF", "Microsoft YaHei UI")
    title := clipboardGui.Add("Text", "x16 y12 w588 h22 Center", "剪贴板已更新")

    clipboardGui.SetFont("s11 cFCFFE0", "Microsoft YaHei UI")
    body := clipboardGui.Add(
        "Edit",
        "x16 y42 w588 h82 ReadOnly Center -VScroll -E0x200 Background3C3C3C",
        ""
    )

    clipboardGui.SetFont("s9 c9FAFAF", "Microsoft YaHei UI")
    foot := clipboardGui.Add("Text", "x16 y132 w588 h18 Center", "3 秒后自动隐藏")

    return { Gui: clipboardGui, Title: title, Body: body, Foot: foot }
}

; 沿用原脚本的 220 字符截断与「内容已截断」提示。
BuildPreview(text) {
    static MaxPreviewChars := 220
    originalLength := StrLen(text)
    return originalLength > MaxPreviewChars
        ? SubStr(text, 1, MaxPreviewChars) "`n…（内容已截断）"
        : text
}

; 把一行文本折算成「半角单位」：CJK / 全角算 2，其余算 1，控制字符忽略。
VisualUnits(s) {
    units := 0
    for ch in StrSplit(s) {
        code := Ord(ch)
        if (code < 32)
            continue
        units += (code > 0x2E80) ? 2 : 1
    }
    return units
}

; 按内容计算窗口 / 控件尺寸：短文本收缩，长文本封顶 620x170。
CalcLayout(preview) {
    ; 最大尺寸沿用原脚本 620x170；左右边距 16 → 内容宽 588。
    static MaxWinW := 620, PadX := 16, MinWinW := 260
    static MaxContentW := 588   ; 620 - 2*16
    static MinContentW := 228   ; 260 - 2*16
    static TopPad := 12, TitleH := 22, Gap1 := 8, Gap2 := 8, FootH := 18, BottomPad := 20
    static MinBodyH := 24, MaxBodyH := 82, LineH := 20
    static UnitsPerLine := 64, MaxLines := 4
    static UnitPx := 9, InnerPad := 24

    lines := 0, maxUnits := 0
    for logicalLine in StrSplit(preview, "`n") {
        u := VisualUnits(logicalLine)
        maxUnits := Max(maxUnits, u)
        lines += Max(1, Ceil(u / UnitsPerLine))
        if (lines >= MaxLines) {
            lines := MaxLines
            maxUnits := Max(maxUnits, UnitsPerLine)
            break
        }
    }
    lines := Max(1, lines)

    contentW := Min(MaxContentW, Max(MinContentW, maxUnits * UnitPx + InnerPad))
    bodyH := Min(MaxBodyH, MinBodyH + (lines - 1) * LineH)
    winW := contentW + 2 * PadX
    winH := TopPad + TitleH + Gap1 + bodyH + Gap2 + FootH + BottomPad

    return {
        W: winW,
        H: winH,
        PadX: PadX,
        TitleY: TopPad,
        TitleH: TitleH,
        BodyY: TopPad + TitleH + Gap1,
        BodyH: bodyH,
        FootY: TopPad + TitleH + Gap1 + bodyH + Gap2,
        FootH: FootH,
        ContentW: contentW
    }
}

ApplyLayout(layout, preview) {
    global ClipboardUi
    ClipboardUi.Body.Value := preview
    ClipboardUi.Title.Move(layout.PadX, layout.TitleY, layout.ContentW, layout.TitleH)
    ClipboardUi.Body.Move(layout.PadX, layout.BodyY, layout.ContentW, layout.BodyH)
    ClipboardUi.Foot.Move(layout.PadX, layout.FootY, layout.ContentW, layout.FootH)
}

; 关键修复：Gui.Show 的 NoActivate 不会提升 z-order，本窗口虽仍是 topmost，
; 却可能排在后来出现的其它置顶窗口之下。显式提到 HWND_TOPMOST 组最前。
BringToFront(hwnd) {
    static HWND_TOPMOST := -1
    static FLAGS := 0x0013   ; SWP_NOSIZE(1) | SWP_NOMOVE(2) | SWP_NOACTIVATE(0x10)
    return DllCall(
        "SetWindowPos",
        "Ptr", hwnd,
        "Ptr", HWND_TOPMOST,
        "Int", 0, "Int", 0, "Int", 0, "Int", 0,
        "UInt", FLAGS,
        "Int"
    )
}

ShowClipboardTip(text) {
    global ClipboardUi
    static BottomOffset := 81

    preview := BuildPreview(text)
    layout := CalcLayout(preview)
    ApplyLayout(layout, preview)

    ; Gui.Show 的坐标是左上角；让窗口底边位于屏幕底部上方 81 px。
    x := Max(0, Round((A_ScreenWidth - layout.W) / 2))
    y := Max(0, A_ScreenHeight - layout.H - BottomOffset)
    ClipboardUi.Gui.Show(
        "x" x " y" y " w" layout.W " h" layout.H " NoActivate"
    )

    ; 无条件重新置顶：不激活、不改变位置与尺寸。
    BringToFront(ClipboardUi.Gui.Hwnd)

    WinSetTransparent(255, "ahk_id " ClipboardUi.Gui.Hwnd)

    ; 每次显示都重置计时器；新的剪贴板内容会延长显示时间。
    SetTimer(HideClipboardTip, -3000)
}

HideClipboardTip(*) {
    global ClipboardUi
    ClipboardUi.Gui.Hide()
}

GetClipboardFilePaths() {
    static CF_HDROP := 15

    if !DllCall("OpenClipboard", "Ptr", 0)
        return ""

    try {
        hDrop := DllCall("GetClipboardData", "UInt", CF_HDROP, "Ptr")
        if !hDrop
            return ""

        count := DllCall(
            "shell32\DragQueryFileW",
            "Ptr", hDrop,
            "UInt", 0xFFFFFFFF,
            "Ptr", 0,
            "UInt", 0,
            "UInt"
        )
        if (count = 0)
            return ""

        result := ""
        Loop count {
            index := A_Index - 1
            length := DllCall(
                "shell32\DragQueryFileW",
                "Ptr", hDrop,
                "UInt", index,
                "Ptr", 0,
                "UInt", 0,
                "UInt"
            )
            if (length = 0)
                continue

            buffer := Buffer((length + 1) * 2, 0)
            DllCall(
                "shell32\DragQueryFileW",
                "Ptr", hDrop,
                "UInt", index,
                "Ptr", buffer.Ptr,
                "UInt", length + 1,
                "UInt"
            )

            path := StrGet(buffer, "UTF-16")
            result .= (result = "" ? "" : "`n") . path
        }
        return result
    } finally {
        DllCall("CloseClipboard")
    }
}
