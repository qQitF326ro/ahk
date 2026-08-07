#HotIf WinActive("- Google Chrome ahk_exe chrome.exe")
RButton:: Gesture.Trigger("Chrome")
#HotIf WinActive("河北省非税云缴费平台-票据查验")
a:: {
    global SendCount_hb := 0
    ToolTip("重新开始")
    SetTimer(() => ToolTip(), -2000)
    return
}
d:: {
    global SendCount_hb
    SendCount_hb++
    if (SendCount_hb = 1) {
        Send("{Text}" Proxy1)
    }
    else if (SendCount_hb = 2) {
        Send("{Text}" Proxy2)
    }
    else if (SendCount_hb = 3) {
        Send("{Text}" Proxy3)
    }
    else if (SendCount_hb = 4) {
        Send("{Text}" Proxy5)
        ToolTip("完成一组填充。")
        SetTimer(() => ToolTip(), -2000)
    }
    else {
        SendCount_hb := 0
        return
    }
    return
}

#HotIf WinActive("图文校对程序 - Google Chrome")
!a:: TogglePanel()
XButton1:: {
Send("{Enter}")
sleep 400
Send("{Right}")
}
Delete:: {
Send "^d"
sleep 50
Send "{Enter}"
}
+WheelDown::Send "^["
+WheelUp::Send "^]"
MButton::SetCapsLockState(!GetKeyState("CapsLock", "T"))
#HotIf


; ============================================================
; Alt+A 状态机（5态）
;   未创建 → 创建显示
;   句柄失效 → 重建
;   激活中 → 隐藏
;   可见非激活 → 激活
;   隐藏 → 显示并激活
; ============================================================
TogglePanel() {
    global Letter_input_panel
    if !IsSet(Letter_input_panel) {
        BuildGui()
        SetTimer(_WatchActiveWindow, 250)
        return
    }
    hwnd := Letter_input_panel.Hwnd
    if !WinExist("ahk_id " hwnd) {
        Letter_input_panel := unset
        BuildGui()
        SetTimer(_WatchActiveWindow, 250)
        return
    }
    if WinActive("ahk_id " hwnd) {
        Letter_input_panel.Hide()
        return
    }
    style := WinGetStyle("ahk_id " hwnd)
    if style & 0x10000000 {
        WinActivate("ahk_id " hwnd)
    } else {
        Letter_input_panel.Show()
        WinActivate("ahk_id " hwnd)
    }
    SetTimer(_WatchActiveWindow, 250)
}

; ============================================================
; 构建GUI：Radio切换行 + 分隔线 + 字母矩阵 + 分隔线 + 标点行
; ============================================================
BuildGui() {
    global Letter_input_panel
    global BW, BH, GAP, MGN, RADIO_H, lineW, guiW, guiH
    global radioY, matrixY, sep2Y, punctY, punctuation_marks

    Letter_input_panel := Gui("+AlwaysOnTop +Caption +MinimizeBox", "俄文校对面板 - by Claude Sonnet 4.6")
    Letter_input_panel.SetFont("s16 bold", "Consolas")

    ; ---------- Radio 切换行（俄文/英文，二选一） ----------
    radRussian := Letter_input_panel.AddRadio("x" MGN " y" radioY " w120 h" RADIO_H " Checked Group", "俄文")
    radEnglish := Letter_input_panel.AddRadio("x" (MGN + 120 + GAP) " y" radioY " w120 h" RADIO_H, "英文")
    radRussian.OnEvent("Click", (*) => _RefreshLetterButtons(false))
    radEnglish.OnEvent("Click", (*) => _RefreshLetterButtons(true))

    ; ---------- 横向分隔线（与字母矩阵等宽） ----------
    lineY := radioY + RADIO_H + 6
    Letter_input_panel.AddText("x" MGN " y" lineY " w" lineW " h2 0x10")   ; SS_ETCHEDHORZ

    ; ---------- 字母矩阵（初始显示俄文） ----------
    _RefreshLetterButtons(false)

    ; ---------- 第二条横向分隔线 ----------
    Letter_input_panel.AddText("x" MGN " y" sep2Y " w" lineW " h2 0x10")
    ; ---------- 标点符号区（多行，固定不变） ----------
    for r, row in punctuation_marks {
        for c, ch in row {
            x   := MGN + (c - 1) * (BW + GAP)
            y   := punctY + (r - 1) * (BH + GAP)
            btn := Letter_input_panel.AddButton("x" x " y" y " w" BW " h" BH, ch)
            btn.OnEvent("Click", _MakeHandler(ch))
        }
    }

    Letter_input_panel.OnEvent("Close", _OnClose)
    Letter_input_panel.OnEvent("ContextMenu", _OnContextMenu)
    Letter_input_panel.Show("w" guiW " h" guiH)

    ; WS_EX_NOACTIVATE：点击按钮不抢夺浏览器焦点
    WinSetExStyle("+0x08000000", "ahk_id " Letter_input_panel.Hwnd)
}

; ============================================================
; 刷新字母矩阵区域：清空当前字母按钮 → 按选中语言重新创建
; 注：AHK v2 控件无 Destroy()，此处以 Visible:=false + 丢弃引用
;     模拟“删除重建”，旧控件仅驻留内存，不影响功能
; ============================================================
_RefreshLetterButtons(useEnglish) {
    global Letter_input_panel, _letterButtons, Russian_alphabet, English_alphabet
    global BW, BH, GAP, MGN, matrixY

    if IsSet(_letterButtons) {
        for btn in _letterButtons
            btn.Visible := false
    }
    _letterButtons := []

    alphabet := useEnglish ? English_alphabet : Russian_alphabet
    for r, row in alphabet {
        for c, ch in row {
            x   := MGN + (c - 1) * (BW + GAP)
            y   := matrixY + (r - 1) * (BH + GAP)
            btn := Letter_input_panel.AddButton("x" x " y" y " w" BW " h" BH, StrUpper(ch) "/" ch)
            btn.OnEvent("Click", _MakeHandler(ch))
            _letterButtons.Push(btn)
        }
    }
}

; ============================================================
; 闭包工厂：字母/标点按钮，直接绑定固定字符
; ============================================================
_MakeHandler(ch) => (ctrl, *) => _InsertChar(ch)

; ============================================================
; 核心输入流程
; 激活浏览器 → Alt+E打开编辑框 → CapsLock处理 → SendText → Enter
; ============================================================
_InsertChar(ch, sendEnter := false) {
    Critical
    global BROWSER_TITLE, SLEEP_ACTIVATE, SLEEP_EDIT

    ; 步骤1：确认浏览器窗口存在并激活
    if !WinExist(BROWSER_TITLE) {
        MsgBox(
            "未找到目标窗口：`n" BROWSER_TITLE "`n`n请确认校对页面已打开。",
            "校对面板 - 错误",
            "OK Icon!"
        )
        return
    }
    WinActivate(BROWSER_TITLE)

    ; 步骤2：等待激活稳定
    Sleep(SLEEP_ACTIVATE)

    ; 步骤3：触发网页内编辑框
    Send("!e")

    ; 步骤4：等待编辑框出现
    Sleep(SLEEP_EDIT)

    ; 步骤5：CapsLock 开启时转大写
    finalChar := (GetKeyState("CapsLock", "T") != GetKeyState("Shift", "P"))
        ? StrUpper(ch)
        : ch

    ; 步骤6：安全输入字符（SendText 不解释特殊符号）
    if (finalChar = "") {
        Send "{Right}"
    } else {
        SendText(finalChar)
    }

    ; 步骤7：Enter 提交修改
    if sendEnter {
        Send("{Enter}")
        Sleep(250)
        Send("{Right}")
    }
}

_OnContextMenu(guiObj, ctrl, item, rightClick, x, y) {
    ; 点到空白区域时 ctrl 不是对象，忽略
    if !IsObject(ctrl) || ctrl.Text = ""
        return
    ; 按钮文本格式为 "Q/q" 或 "А/а"，取 "/" 后的小写字符；标点无 "/" 直接取原文本
    parts := StrSplit(ctrl.Text, "/")
    ch := parts.Length >= 2 ? parts[2] : parts[1]
    if ch != ""
        _InsertChar(ch, true)
}

; ============================================================
; GUI关闭：释放全局引用，允许下次 Alt+A 重新创建
; ============================================================
_OnClose(guiObj) {
    global Letter_input_panel
    SetTimer(_WatchActiveWindow, 0)
    Letter_input_panel := unset
}

; ============================================================
; 定时器：根据当前活动窗口是否为 BROWSER_TITLE 自动显隐面板
; ============================================================
_WatchActiveWindow() {
    global Letter_input_panel, BROWSER_TITLE

    if !IsSet(Letter_input_panel) || !DllCall("IsWindow", "ptr", Letter_input_panel.Hwnd, "int")
        return

    if WinActive(BROWSER_TITLE) {
        if !WinActive("ahk_id " Letter_input_panel.Hwnd)
            Letter_input_panel.Show("NoActivate")
    } else if WinActive("ahk_id " Letter_input_panel.Hwnd) {
        return
    } else {
        Letter_input_panel.Hide()
    }
}