SetKeyDelay(0, 10)

; ---------------------------------------------------------------------------
; AutoSavePrototype.ahk
;
; 后台自动保存原型，不要求目标窗口位于前台。
;
; 处理范围：
;   Microsoft Word、Excel、PowerPoint、WPS 文档、WPS 表格。
;   已按要求取消记事本。
;
; 保存策略：
;   1. SetTimer 每 3 秒执行一次。
;   2. 通过 Windows Running Object Table (ROT) 枚举所有已注册的 Office/WPS
;      COM 对象。这样可同时看到多个独立应用实例，而不受 ComObjActive
;      只返回一个活动实例的限制。
;   3. 对每个应用实例枚举全部文档，只保存 Saved=False 且已有磁盘路径、
;      且非只读的文档。保存调用为 COM Document/Save 或 Presentation/Save，
;      不切换前台窗口。
;   4. 对 ROT 没覆盖、但被窗口组命中的窗口，使用 ControlSend 向该窗口
;      后台投递 Ctrl+S，作为版本差异或 COM 注册失败时的兜底。
;   5. COM 保存不抢焦点，可始终后台执行；ControlSend 兜底仅在键鼠停止
;      1.5 秒后执行。出现对话框、未命名新文档、只读文档或无法确定的窗口
;      时跳过并写日志。
;   6. WPS 2019 的 COM Save() 会激活自身窗口，因此 WPS 文字/WPS 表格
;      仅在对应窗口已是前台时保存；后台 WPS 直接跳过。
;
; 日志：A_ScriptDir\AutoSavePrototype.log，UTF-8（首次创建带 BOM）。
;
; 说明：
;   ControlSend 使用 PostMessage，不激活窗口，但 Office 使用自定义控件，
;   因此它只是兜底，不能保证所有版本都成功；COM 路径是主路径。
; ---------------------------------------------------------------------------

global EDITOR_GROUP          := "AutoSaveEditors"
global DETECT_INTERVAL_MS    := 5000
global INPUT_IDLE_MS         := 1500
global FALLBACK_COOLDOWN_MS  := 10000
global COM_SAVE_COOLDOWN_MS  := 8000
global WPS_FOREGROUND_ONLY   := true
global LOG_PATH              := "R:\Users\AutoSavePrototype.log" ; A_ScriptDir "\AutoSavePrototype.log"
global LAST_FALLBACK_TICK    := Map()
global LAST_COM_SAVE_TICK    := Map()

SetupEditorGroup()

; 供自动验证使用，不影响正常双击运行。
if (A_Args.Length >= 1 && A_Args[1] = "--validate")
    ExitApp(0)

if (A_Args.Length >= 1 && A_Args[1] = "--scan-rot") {
    objects := EnumerateRunningObjectTable()
    LogLine("DIAG", "ROT 扫描完成 | objects=" objects.Length
        . " | admin=" A_IsAdmin
        . " | bits=" A_PtrSize * 8)
    ExitApp(0)
}

if (A_Args.Length >= 1 && A_Args[1] = "--test-wps-gate") {
    failures := 0
    cases := [
        {exe: "wps.exe", target: 100, active: 100, expected: false},
        {exe: "wps.exe", target: 100, active: 200, expected: true},
        {exe: "et.exe", target: 0, active: 0, expected: true},
        {exe: "excel.exe", target: 100, active: 200, expected: false},
        {exe: "winword.exe", target: 100, active: 200, expected: false}
    ]
    for test in cases {
        actual := ShouldSkipWpsBackground(
            test.exe,
            test.target,
            test.active
        )
        if (actual != test.expected)
            failures++
    }
    LogLine("DIAG", "WPS 前台门禁测试 | cases=" cases.Length
        . " | failures=" failures)
    ExitApp(failures ? 1 : 0)
}

if (A_Args.Length >= 1 && A_Args[1] = "--test-cell-edit-gate") {
    failures := 0
    cases := [
        {cls: "EXCEL7", caret: 123, expected: false},
        {cls: "EXCEL6", caret: 123, expected: true},
        {cls: "EXCEL6", caret: 0, expected: false},
        {cls: "RICHEDIT60W", caret: 123, expected: true},
        {cls: "Edit", caret: 123, expected: true},
        {cls: "Edit", caret: 0, expected: false}
    ]
    for test in cases {
        actual := IsSpreadsheetEditorClass(test.cls, test.caret)
        if (actual != test.expected)
            failures++
    }
    LogLine("DIAG", "单元格编辑门禁测试 | cases=" cases.Length
        . " | failures=" failures)
    ExitApp(failures ? 1 : 0)
}

LogLine("INFO", "脚本启动 | mode=background"
    . " | interval_ms=" DETECT_INTERVAL_MS
    . " | fallback_input_idle_ms=" INPUT_IDLE_MS
    . " | fallback_cooldown_ms=" FALLBACK_COOLDOWN_MS
    . " | wps_foreground_only=" WPS_FOREGROUND_ONLY
    . " | log=" LOG_PATH)

SetTimer(AutoSaveTick, DETECT_INTERVAL_MS)


SetupEditorGroup() {
    global EDITOR_GROUP

    ; 只按进程名加入窗口组。类名和标题会随 Office/WPS 版本、标签式界面
    ; 和文件改名变化，进程名更稳定。
    GroupAdd(EDITOR_GROUP, "ahk_exe WINWORD.EXE")   ; Microsoft Word
    GroupAdd(EDITOR_GROUP, "ahk_exe EXCEL.EXE")     ; Microsoft Excel
    GroupAdd(EDITOR_GROUP, "ahk_exe POWERPNT.EXE")  ; Microsoft PowerPoint
    GroupAdd(EDITOR_GROUP, "ahk_exe wps.exe")       ; WPS 文档
    GroupAdd(EDITOR_GROUP, "ahk_exe et.exe")        ; WPS 表格
}


AutoSaveTick() {
    try {
        ; COM 保存不改变前台焦点，因此可以始终在后台执行。
        ; ControlSend 兜底会在 SaveAllDirtyDocuments 内单独等待输入空闲。
        stats := SaveAllDirtyDocuments()

        action := (stats.comSaved > 0 || stats.fallbackSent > 0)
            ? "TRIGGERED"
            : "SKIP"
        LogLine("CHECK", "rot_objects=" stats.rotObjects
            . " | com_apps=" stats.comApps
            . " | com_docs=" stats.comDocs
            . " | dirty_docs=" stats.dirtyDocs
            . " | com_saved=" stats.comSaved
            . " | fallback_checked=" stats.fallbackChecked
            . " | fallback_sent=" stats.fallbackSent
            . " | errors=" stats.errors
            . " | action=" action)
    } catch as err {
        LogLine("ERROR", "定时器异常 | message=" QuoteLog(err.Message)
            . " | extra=" QuoteLog(err.Extra))
    }
}


SaveAllDirtyDocuments() {
    global COM_SAVE_COOLDOWN_MS, FALLBACK_COOLDOWN_MS
    global LAST_COM_SAVE_TICK, LAST_FALLBACK_TICK, EDITOR_GROUP

    stats := {
        rotObjects: 0,
        comApps: 0,
        comDocs: 0,
        dirtyDocs: 0,
        comSaved: 0,
        fallbackChecked: 0,
        fallbackSent: 0,
        errors: 0
    }

    ; covered.pids 表示该进程中的全部文档已通过 COM 枚举完成；
    ; covered.names 用于即使拿不到 PID 时，也能按文档名排除窗口。
    coverage := {pids: Map(), names: Map()}
    seenApps := Map()
    seenDocs := Map()

    try {
        rotItems := EnumerateRunningObjectTable()
    } catch as err {
        stats.errors++
        rotItems := []
        LogLine("ERROR", "读取 Running Object Table 失败 | message="
            . QuoteLog(err.Message))
    }

    stats.rotObjects := rotItems.Length

    for item in rotItems {
        obj := item.obj
        kind := ClassifyOfficeApplication(obj)
        app := obj

        ; ROT 可能直接返回文档对象，也可能是 Application 对象。
        if !kind {
            try {
                app := obj.Application
                kind := ClassifyOfficeApplication(app)
            } catch {
                kind := ""
            }
        }

        if kind {
            appHwnd := GetApplicationWindowHwnd(app, kind)
            appPid := appHwnd ? WinGetPID("ahk_id " appHwnd) : 0
            appExe := appHwnd
                ? StrLower(WinGetProcessName("ahk_id " appHwnd))
                : ""
            appKey := appHwnd
                ? "hwnd:" appHwnd
                : "ptr:" SafeComObjValue(app)

            if seenApps.Has(appKey)
                continue
            seenApps[appKey] := true
            stats.comApps++

            ; WPS 2019 的 COM Save() 会激活自身窗口。后台时直接跳过；
            ; 标记 PID 覆盖，避免后续 ControlSend 又尝试保存同一窗口。
            activeHwnd := appHwnd ? WinActive("ahk_id " appHwnd) : 0
            if ShouldSkipWpsBackground(appExe, appHwnd, activeHwnd) {
                if appPid
                    coverage.pids[appPid] := true
                LogLine("SKIP", "source=com"
                    . " | wps=" true
                    . " | exe=" appExe
                    . " | hwnd=" appHwnd
                    . " | action=SKIP_WPS_BACKGROUND"
                    . " | detail=WPS 保存会抢焦点，仅在前台执行")
                continue
            }

            ; Excel/WPS 表格执行 COM Save 会结束当前单元格编辑。检测到
            ; EXCEL6 等编辑控件持有 caret 时，整轮跳过该表格应用。
            if (kind = "spreadsheet"
                && appHwnd
                && IsSpreadsheetCellEditActive(appHwnd)) {
                if appPid
                    coverage.pids[appPid] := true
                LogLine("SKIP", "source=com"
                    . " | kind=spreadsheet"
                    . " | exe=" appExe
                    . " | hwnd=" appHwnd
                    . " | action=SKIP_CELL_EDIT"
                    . " | detail=用户正在编辑单元格")
                continue
            }

            collected := CollectApplicationDocuments(app, kind)
            for doc in collected.docs {
                ProcessOfficeDocument(
                    doc,
                    kind,
                    "com",
                    coverage,
                    seenDocs,
                    stats,
                    COM_SAVE_COOLDOWN_MS
                )
            }

            ; 只有完整枚举成功才按 PID 标记覆盖；若中途失败，保留
            ; ControlSend 兜底机会。
            if (collected.complete && appPid) {
                coverage.pids[appPid] := true
            }

            if !collected.complete {
                stats.errors++
                LogLine("ERROR", "应用文档枚举不完整 | app=" QuoteLog(SafeAppName(app))
                    . " | pid=" appPid
                    . " | kind=" kind
                    . " | error=" QuoteLog(collected.error))
            }
            continue
        }

        ; 有些版本的 WPS 可能把文档对象直接放进 ROT，而 Application
        ; 属性不可访问。仅当显示名明确带 Office/WPS 文档扩展名时，
        ; 才把该对象按文档对象直接处理。
        directKind := KindFromDocumentDisplayName(item.display)
        if directKind {
            ProcessOfficeDocument(
                obj,
                directKind,
                "rot-direct",
                coverage,
                seenDocs,
                stats,
                COM_SAVE_COOLDOWN_MS
            )
        }
    }

    ; 对 COM 没覆盖的窗口进行后台 ControlSend 兜底。
    windows := WinGetList("ahk_group " EDITOR_GROUP)
    inputBusy := IsUserInputBusy()
    for hwnd in windows {
        if coverage.pids.Has(WinGetPID("ahk_id " hwnd))
            continue

        stats.fallbackChecked++
        title := WinGetTitle("ahk_id " hwnd)
        winClass := WinGetClass("ahk_id " hwnd)
        windowExe := StrLower(WinGetProcessName("ahk_id " hwnd))
        prefix := "hwnd=" hwnd
            . " | exe=" windowExe
            . " | class=" winClass
            . " | title=" QuoteLog(title)

        if (!DllCall("IsWindowVisible", "Ptr", hwnd, "Int")
            || title = ""
            || IsProtectedDialogWindow(hwnd, winClass)) {
            continue
        }

        if WindowCoveredByName(title, coverage.names)
            continue

        if LooksUntitled(title) {
            LogLine("SKIP", prefix
                . " | state=UNKNOWN"
                . " | action=SKIP_UNNAMED"
                . " | detail=标题像未命名文档，避免触发另存为")
            continue
        }

        if (WPS_FOREGROUND_ONLY && IsWpsProcess(windowExe)) {
            if ShouldSkipWpsBackground(
                windowExe,
                hwnd,
                WinActive("ahk_id " hwnd)
            ) {
                LogLine("SKIP", prefix
                    . " | action=SKIP_WPS_BACKGROUND"
                    . " | detail=WPS 窗口不在前台")
                continue
            }

            ; WPS 2019 的标题星号可作为可靠的未保存提示。
            if !HasDirtyTitleMarker(title) {
                LogLine("SKIP", prefix
                    . " | state=SAVED_OR_UNKNOWN"
                    . " | action=SKIP_WPS_NOT_DIRTY"
                    . " | detail=前台 WPS 标题未显示 *")
                continue
            }
        }

        if (IsSpreadsheetProcess(windowExe)
            && IsSpreadsheetCellEditActive(hwnd)) {
            LogLine("SKIP", prefix
                . " | action=SKIP_CELL_EDIT"
                . " | detail=用户正在编辑单元格")
            continue
        }

        if inputBusy
            continue

        if (LAST_FALLBACK_TICK.Has(hwnd)
            && A_TickCount - LAST_FALLBACK_TICK[hwnd] < FALLBACK_COOLDOWN_MS) {
            continue
        }

        try {
            ; ControlSend 使用 PostMessage，不激活目标窗口。使用显式
            ; Ctrl down/up，避免右键菜单等因 Alt 修饰而产生副作用。
            controlHwnd := GetOfficeSaveControl(hwnd)
            if !controlHwnd {
                stats.errors++
                LAST_FALLBACK_TICK[hwnd] := A_TickCount
                LogLine("ERROR", prefix
                    . " | action=CONTROL_NOT_FOUND"
                    . " | detail=未找到 EXCEL7 或 _WwG 文档控件")
                continue
            }

            ControlSend("{Ctrl down}s{Ctrl up}", controlHwnd, "ahk_id " hwnd)
            LAST_FALLBACK_TICK[hwnd] := A_TickCount
            stats.fallbackSent++
            LogLine("FALLBACK", prefix
                . " | state=UNKNOWN"
                . " | action=CONTROL_SEND_CTRL_S"
                . " | control=" WinGetClass("ahk_id " controlHwnd)
                . " | detail=COM 未覆盖该窗口，已后台投递保存键")
        } catch as err {
            stats.errors++
            LogLine("ERROR", "ControlSend 失败 | " prefix
                . " | message=" QuoteLog(err.Message))
        }
    }

    return stats
}


GetOfficeSaveControl(hwnd) {
    winClass := WinGetClass("ahk_id " hwnd)
    targetClass := winClass = "XLMAIN" ? "EXCEL7"
        : winClass = "OpusApp" ? "_WwG"
        : ""

    if (targetClass = "")
        return 0

    for control in WinGetControlsHwnd("ahk_id " hwnd) {
        if (WinGetClass("ahk_id " control) = targetClass)
            return control
    }
    return 0
}


EnumerateRunningObjectTable() {
    ; IRunningObjectTable 方法索引：
    ;   0-2 IUnknown，6 GetObject，9 EnumRunning。
    ; IEnumMoniker::Next 为 3，IMoniker::GetDisplayName 为 20。
    pRot := 0
    hr := DllCall("ole32\GetRunningObjectTable"
        , "UInt", 0
        , "Ptr*", &pRot
        , "Int")
    if (hr != 0 || !pRot)
        throw Error("GetRunningObjectTable 失败，HRESULT=0x"
            . Format("{:08X}", hr))

    rot := ComValue(0xD, pRot)
    pEnum := 0
    ComCall(9, rot, "Ptr*", &pEnum)
    if !pEnum
        throw Error("IROT::EnumRunning 返回空指针")

    enumObj := ComValue(0xD, pEnum)
    pBindCtx := 0
    DllCall("ole32\CreateBindCtx", "UInt", 0, "Ptr*", &pBindCtx, "Int")
    bindCtx := pBindCtx ? ComValue(0xD, pBindCtx) : 0
    result := []

    loop {
        pMoniker := 0
        fetched := 0
        ComCall(3, enumObj
            , "UInt", 1
            , "Ptr*", &pMoniker
            , "UInt*", &fetched)
        if (!fetched || !pMoniker)
            break

        moniker := ComValue(0xD, pMoniker)
        displayName := ""
        pDisplayName := 0
        try {
            if bindCtx {
                ComCall(20, moniker
                    , "Ptr", pBindCtx
                    , "Ptr", 0
                    , "Ptr*", &pDisplayName)
                if pDisplayName
                    displayName := StrGet(pDisplayName, "UTF-16")
            }
        } catch {
            ; 显示名只用于日志和直接文档兜底；读取失败不影响读取对象。
        } finally {
            if pDisplayName
                DllCall("ole32\CoTaskMemFree", "Ptr", pDisplayName)
        }

        pObject := 0
        try {
            ComCall(6, rot, "Ptr", pMoniker, "Ptr*", &pObject)
            if pObject {
                unknown := ComValue(0xD, pObject)
                try {
                    idispatch := ComObjQuery(
                        unknown,
                        "{00020400-0000-0000-C000-000000000046}"
                    )
                    result.Push({
                        obj: idispatch,
                        display: displayName
                    })
                } catch {
                    ; 不实现 IDispatch 的 ROT 项不属于当前 Office 范围。
                }
            }
        } catch {
            ; 单个 ROT 项失效不应阻断其余实例。
        }
    }

    return result
}


ClassifyOfficeApplication(app) {
    ; Office/WPS 对象模型兼容：Documents、Workbooks、Presentations
    ; 三套集合可用来判定应用类型，不依赖本地化后的应用名称。
    try {
        if (app.Documents.Count >= 0)
            return "writer"
    }
    try {
        if (app.Workbooks.Count >= 0)
            return "spreadsheet"
    }
    try {
        if (app.Presentations.Count >= 0)
            return "presentation"
    }
    return ""
}


CollectApplicationDocuments(app, kind) {
    docs := []
    try {
        switch kind {
            case "writer":
                count := app.Documents.Count
                loop count
                    docs.Push(app.Documents.Item(A_Index))
            case "spreadsheet":
                count := app.Workbooks.Count
                loop count
                    docs.Push(app.Workbooks.Item(A_Index))
            case "presentation":
                count := app.Presentations.Count
                loop count
                    docs.Push(app.Presentations.Item(A_Index))
        }
        return {docs: docs, complete: true, error: ""}
    } catch as err {
        return {
            docs: docs,
            complete: false,
            error: err.Message
        }
    }
}


ProcessOfficeDocument(doc, kind, source, coverage, seenDocs, stats, cooldownMs) {
    global LAST_COM_SAVE_TICK

    name := ""
    path := ""
    fullName := ""
    saved := false
    readOnly := false

    try name := doc.Name
    try path := doc.Path
    try fullName := doc.FullName
    try saved := !!doc.Saved
    try readOnly := !!doc.ReadOnly

    AddCoveredName(coverage.names, name)
    AddCoveredName(coverage.names, fullName)

    docKey := fullName ? StrLower(fullName)
        : kind "|" StrLower(name) "|" source
    if seenDocs.Has(docKey)
        return
    seenDocs[docKey] := true
    stats.comDocs++

    if saved
        return

    stats.dirtyDocs++
    prefix := "source=" source
        . " | kind=" kind
        . " | name=" QuoteLog(name)
        . " | path=" QuoteLog(path)

    if readOnly {
        LogLine("SKIP", prefix
            . " | state=UNSAVED"
            . " | action=SKIP_READONLY")
        return
    }

    if (path = "") {
        LogLine("SKIP", prefix
            . " | state=UNSAVED"
            . " | action=SKIP_NO_PATH"
            . " | detail=文档尚未保存到磁盘，避免自动触发另存为")
        return
    }

    if (LAST_COM_SAVE_TICK.Has(docKey)
        && A_TickCount - LAST_COM_SAVE_TICK[docKey] < cooldownMs) {
        LogLine("SKIP", prefix
            . " | state=UNSAVED"
            . " | action=COOLDOWN")
        return
    }

    LAST_COM_SAVE_TICK[docKey] := A_TickCount
    try {
        doc.Save()
        stats.comSaved++

        savedNow := false
        try savedNow := !!doc.Saved
        LogLine("SAVE", prefix
            . " | action=COM_SAVE"
            . " | saved_confirmed=" (savedNow ? "true" : "false"))
    } catch as err {
        stats.errors++
        LogLine("ERROR", prefix
            . " | action=COM_SAVE_FAILED"
            . " | message=" QuoteLog(err.Message))
    }
}


GetApplicationWindowHwnd(app, kind) {
    hwnd := 0
    try hwnd := app.Hwnd
    if (!hwnd && kind = "writer") {
        try hwnd := app.ActiveWindow.Hwnd
    } else if (!hwnd && kind = "spreadsheet") {
        try hwnd := app.ActiveWindow.Hwnd
    } else if (!hwnd && kind = "presentation") {
        try hwnd := app.ActiveWindow.HWND
    }
    if (!hwnd || !WinExist("ahk_id " hwnd))
        return 0

    ; 统一比较顶层窗口，避免 COM 返回的子窗口句柄导致 WinActive 误判。
    rootHwnd := DllCall("GetAncestor", "Ptr", hwnd, "UInt", 2, "Ptr")
    return rootHwnd ? rootHwnd : hwnd
}


SafeComObjValue(obj) {
    try {
        return ComObjValue(obj)
    } catch {
        return 0
    }
}


SafeAppName(app) {
    try {
        return app.Name
    } catch {
        return "unknown"
    }
}


KindFromDocumentDisplayName(displayName) {
    if RegExMatch(displayName, "i)\.(docx?|docm|dotx?|dotm|rtf|wps)$")
        return "writer"
    if RegExMatch(displayName, "i)\.(xlsx?|xlsm|xlsb|xltx?|xltm|et|csv)$")
        return "spreadsheet"
    if RegExMatch(displayName, "i)\.(pptx?|pptm|ppsx?|ppsm|potx?|potm|dps)$")
        return "presentation"
    return ""
}


AddCoveredName(store, value) {
    text := Trim("" value)
    if (StrLen(text) < 3)
        return

    store[text] := true
    baseName := RegExReplace(text, "\.[^.\\/]+$", "")
    if (baseName != text)
        store[baseName] := true
}


WindowCoveredByName(title, names) {
    for name, _ in names {
        if InStr(title, name, false)
            return true
    }
    return false
}


IsWpsProcess(exeName) {
    return exeName = "wps.exe" || exeName = "et.exe"
}


ShouldSkipWpsBackground(exeName, targetHwnd, activeHwnd) {
    global WPS_FOREGROUND_ONLY
    return WPS_FOREGROUND_ONLY
        && IsWpsProcess(exeName)
        && (!targetHwnd || activeHwnd != targetHwnd)
}


IsSpreadsheetProcess(exeName) {
    return exeName = "excel.exe" || exeName = "et.exe"
}


IsSpreadsheetCellEditActive(hwnd) {
    ; 只有该表格窗口就是当前前台窗口时，线程级焦点才可作为编辑判据。
    if (WinActive("ahk_id " hwnd) != hwnd)
        return false
    if (WinGetClass("ahk_id " hwnd) != "XLMAIN")
        return false

    threadId := DllCall("GetWindowThreadProcessId"
        , "Ptr", hwnd
        , "Ptr", 0
        , "UInt")
    size := A_PtrSize = 8 ? 72 : 48
    info := Buffer(size, 0)
    NumPut("UInt", size, info, 0)
    if !DllCall("GetGUIThreadInfo"
        , "UInt", threadId
        , "Ptr", info
        , "Int")
        return false

    focusHwnd := NumGet(info, A_PtrSize = 8 ? 16 : 12, "Ptr")
    caretHwnd := NumGet(info, A_PtrSize = 8 ? 48 : 28, "Ptr")
    focusClass := focusHwnd
        ? WinGetClass("ahk_id " focusHwnd)
        : ""

    return IsSpreadsheetEditorClass(focusClass, caretHwnd)
}


IsSpreadsheetEditorClass(focusClass, caretHwnd) {
    if !caretHwnd
        return false
    return focusClass = "EXCEL6"
        || focusClass = "Edit"
        || SubStr(focusClass, 1, 8) = "RichEdit"
}


HasDirtyTitleMarker(title) {
    return InStr(title, "*", false) > 0
}


LooksUntitled(title) {
    ; 同时覆盖常见中英文新建文档标题。即使无法取得 COM 状态，
    ; 也不把未命名文档的 Ctrl+S 变成“另存为”弹窗。
    if InStr(title, "Untitled", false)
        || InStr(title, "无标题", false)
        || InStr(title, "未命名", false)
        return true

    return RegExMatch(title, "i)^(Document|Book|Presentation)[0-9]+")
        || RegExMatch(title, "^(文档|工作簿|演示文稿)[0-9]+")
}


IsProtectedDialogWindow(hwnd, winClass) {
    if (winClass = "#32770")
        return true
    if InStr(winClass, "Dialog", false)
        return true
    if !DllCall("IsWindowEnabled", "Ptr", hwnd, "Int")
        return true
    return false
}


IsUserInputBusy() {
    global INPUT_IDLE_MS

    if (A_TimeIdlePhysical < INPUT_IDLE_MS)
        return true

    return GetKeyState("Ctrl", "P")
        || GetKeyState("Shift", "P")
        || GetKeyState("Alt", "P")
        || GetKeyState("LWin", "P")
        || GetKeyState("RWin", "P")
        || GetKeyState("LButton", "P")
        || GetKeyState("RButton", "P")
        || GetKeyState("MButton", "P")
}


QuoteLog(value) {
    text := SafeLogText(value)
    return Chr(34) text Chr(34)
}


SafeLogText(value) {
    return StrReplace(StrReplace("" value, "`r", " "), "`n", " ")
}


LogLine(level, message) {
    global LOG_PATH

    line := FormatTime(A_Now, "yyyy-MM-dd HH:mm:ss")
        . " | " level " | " SafeLogText(message) "`r`n"

    try {
        FileAppend(line, LOG_PATH, "UTF-8")
    } catch {
        fallbackPath := A_Temp "\AutoSavePrototype.log"
        try {
            FileAppend(line, fallbackPath, "UTF-8")
            LOG_PATH := fallbackPath
        }
    }
}
