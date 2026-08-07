; --- 常量定义 ---
EVENT_SYSTEM_FOREGROUND := 0x0003  ; 窗口激活
EVENT_OBJECT_SHOW := 0x8002
OBJID_WINDOW := 0
INDEXID_CONTAINER := 0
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

SetTimer(CheckUCADInput, 0)
SetTimer(CheckInputMethod, 0)
SetTimer(CheckDataListView, 0)
SetTimer(TimerController, 2000)
SetTimer(ManualinTimer, 0)
OnClipboardChange ClipboardChanged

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
    if WinActive("Photoshop ahk_class PSDialogBox") {
        OutputText := ControlGetText("Static2")
        if (OutputText = "无法完成请求，因为它不是所指类型的文档。") {
            PostMessage(0x00F5, 0, 0, "Button1")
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

HandleWinEvent(hWinEventHook, event, hwnd, idObject, idChild, idEventThread, dwmsEventTime) {
    ; 过滤：只处理窗口对象
    if (idObject != 0 || idChild != 0 || hwnd = 0)
        return
    ; ✅ 1. 只处理顶级窗口
    ; GA_ROOT = 2
    if DllCall("GetAncestor", "ptr", hwnd, "uint", 2) != hwnd
        return
    ; 窗口有效性检查
    try {
        if !DllCall("IsWindow", "ptr", hwnd)
            return
    } catch {
        return
    }
    ; --- 逻辑 1: 处理窗口显示/创建 ---
    if (event == 0x8002) {
        ; ✅ 3. 禁止重复 SetTimer（按 hwnd 去重）
        static pending := Map()
        if pending.Has(hwnd)
            return
        pending[hwnd] := true
        SetTimer(() => (
            pending.Delete(hwnd),
            CheckNewWindow(hwnd)
        ), -50)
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
    if !WinExist("ahk_id " hwnd)
        return
    if ProcessedHwnd.Has(hwnd)
        return
    ProcessedHwnd[hwnd] := true
    ; 1. 检查是否在关闭名单中
    ; 使用 DetectHiddenWindows 确保即使还没完全显示的窗口也能被抓到
    if WinExist("ahk_group WinCloselist ahk_id " hwnd) {
        WinClose("ahk_id " hwnd)
        return
    }
    ; 2. 如果不是关闭名单，则尝试置底逻辑
    ProcessNewWindowLogic(hwnd)
}
ProcessNewWindowLogic(targetHwnd) {
    global LastContextHwnd, PosX, PosY
    Sleep(-1)
    if (!LastContextHwnd || !WinExist("ahk_id " LastContextHwnd))
        return
    try {
        ctxProcName := WinGetProcessName("ahk_id " LastContextHwnd)
        ctxTitle := WinGetTitle("ahk_id " LastContextHwnd)
        newProcName := WinGetProcessName("ahk_id " targetHwnd)
        newTitle := WinGetTitle("ahk_id " targetHwnd)
    } catch {
        return
    }
    shouldSendToBottom := false
    ; 情况 A: 活动窗口是 "灰色 Photoshop"
    if (InStr(ctxTitle, "灰色") && ctxProcName = "Photoshop.exe") {
        if (newProcName = "UCADinput.exe" || InStr(ctxTitle, "中国人寿理赔影像处理工具")
            || newProcName = "CLICImgFix.exe" || newProcName = "datum003.exe")
            shouldSendToBottom := true
    }
    ; 情况 B: 活动窗口是 "UCADinput.exe"
    else if (ctxProcName = "UCADinput.exe") {
        if (InStr(ctxTitle, "中国人寿理赔影像处理工具") || newProcName = "CLICImgFix.exe" || newProcName = "datum003.exe") {
            shouldSendToBottom := true
        }
        else if (newProcName = "UCADinput.exe" && InStr(newTitle, "UCAD-Lekkerland")) {
            aList := WinGetList("UCAD-Lekkerland ahk_exe UCADinput.exe")
            if (aList.Length > 1)
                shouldSendToBottom := true
        }
    }
    if (shouldSendToBottom) {
        Sleep(100) ; 给窗口一点渲染时间
        try {
            WinMoveBottom("ahk_id " targetHwnd)
            if WinExist("ahk_id " LastContextHwnd) {
                WinActivate("ahk_id " LastContextHwnd)
                if (IsSet(PosX) && IsSet(PosY))
                    Click(PosX, PosY)
            }
        }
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
CheckWindowCondition() {
    static CrossHairMode := 0
    if WinActive("ahk_group CrosshairTargets") {
        if (CrossHairMode != 1) {
            try Run FSCrossHairRun
            CrossHairMode := 1
        }
    } else {
        if (CrossHairMode = 1) {
            try Run("D:\program\FSCapture\FSCrossHair.exe")
            CrossHairMode := 0
        }
    }
}

ClipboardChanged(DataType) {
    static ClipboardChangedGUI := ""
    ; DataType: 0=空, 1=文本, 2=非文本
    if (DataType != 1)
        return
    ; 获取剪贴板原始文本 (v2 使用 A_Clipboard)
    try clipText := A_Clipboard
    catch
        return
    textLength := StrLen(clipText)
    ; 排除过大的文本或空文本
    if (textLength >= 25600 || textLength = 0)
        return
    ; --- 方案二：处理文本，最多保留5行 ---
    displayContent := ""
    lines := StrSplit(clipText, "`n", "`r") ; 按换行符分割
    ; v2 使用 .Length 获取数组长度
    maxLines := lines.Length
    loopCount := (maxLines > 5) ? 5 : maxLines
    loop loopCount {
        displayContent .= lines[A_Index] . (A_Index = loopCount ? "" : "`n")
    }
    if (maxLines > 5)
        displayContent .= "`n...... (此处省略 " . (maxLines - 5) . " 行)"
    ; 如果窗口已存在，先销毁
    if (ClipboardChangedGUI) {
        try ClipboardChangedGUI.Destroy()
    }
    ; 创建新的 GUI 对象
    ClipboardChangedGUI := Gui("+AlwaysOnTop -Caption +ToolWindow +Owner", "ClipboardGUI")
    ClipboardChangedGUI.MarginX := 15
    ClipboardChangedGUI.MarginY := 10
    ClipboardChangedGUI.BackColor := "70ACDB"
    ClipboardChangedGUI.SetFont("s14 c333333", "Microsoft YaHei")
    ; 定义关闭窗口的嵌套函数
    CloseClipboardGUI(*) {
        try ClipboardChangedGUI.Destroy()
        ClipboardChangedGUI := "" ; 清空变量
    }
    ; 添加显示文本，并绑定点击事件
    txt1 := ClipboardChangedGUI.Add("Text", , displayContent)
    txt1.OnEvent("Click", CloseClipboardGUI)
    ClipboardChangedGUI.SetFont("s10 c666666")
    txt2 := ClipboardChangedGUI.Add("Text", , "------------------------------------`n字符数: " textLength " (点击窗口可立即关闭)")
    txt2.OnEvent("Click", CloseClipboardGUI)
    ; 显示窗口
    yPos := A_ScreenHeight - 200
    ClipboardChangedGUI.Show("xCenter y" Pos2Y " AutoSize NoActivate")
    ; 2秒后自动关闭
    ; v2 SetTimer 需要传入函数对象
    SetTimer CloseClipboardGUI, -2000
}

