ManualinTimer() {
    ; ===== 静态变量 =====
    static LastHwnd := 0
    ; ===== 1. 需要直接关闭的窗口 =====
    closeList := [
        ["加壳 ahk_class #32770", "程序未加壳，请通知研发部！"],
        ["manualin ahk_class #32770", "已经到最后一个框！"],
        ["manualin ahk_class #32770", "已经到了最后一个任务，没有任务了，程序即将退出！"]
    ]
    for item in closeList {
        title := item[1]
        text := item[2]
        hwnd := WinExist(title)
        if (hwnd && WinGetText(hwnd) ~= text) {
            WinClose(hwnd)
        }
    }
    ; ===== 2. 点击按钮窗口 =====
    hwndBtn := WinExist("相关文字 ahk_class #32770")
    if (hwndBtn) {
        hBtn := ControlGetHwnd("Button1", hwndBtn)
        if (hBtn) {
            PostMessage(0x00F5, 0, 0, hBtn)
        }
    }
    ; ===== 3. 活动窗口发送快捷键（只发送一次） =====
    hwnd := WinActive("手工录入之录入程序 ahk_class #32770")
    if !hwnd
        return
    if (hwnd != LastHwnd) {
        LastHwnd := hwnd
        If WinActive("手工录入之录入程序 ahk_class #32770")
            Send "^+f"
            Send "^."
    }
    
}
ModifyWordTimer() {
    static LastHwnd := 0
    ; ===== 1. 直接关闭窗口 =====
    if hwnd := WinExist("热键 ahk_class #32770") {
        WinClose(hwnd)
    }
    if hwnd := WinExist("ModifyWord ahk_class #32770", "该包数据已改完!") {
        WinClose(hwnd)
    }
    ; ===== 2. 特殊流程窗口 =====
    if WinActive("ModifyWord ahk_class #32770", "目录下所有任务已处理完成！") {
        hwnd := WinActive("A")
        WinClose(hwnd)
        Sleep 100
        ; 关闭最近窗口：改字程序之改字
        if hwnd2 := WinExist("改字程序之改字") {
            WinClose(hwnd2)
        }
    }
    ; ===== 3. 输入法切换（只触发一次） =====
    hwnd := WinActive("改字程序之改字")
    if !hwnd
        return
    if (hwnd != LastHwnd) {
        LastHwnd := hwnd
        If WinActive("改字程序之改字")
            Send "^+f"
            Send "^."
    }
}
CheckBox06() {
    static LastHwnd := 0
    ; Box06 - 已到最后一版！
    if WinExist("Box06", "已到最后一版！")
        WinClose()
    ; Box06 - 没有下一个任务
    if WinExist("Box06", "没有下一个任务")
        WinClose()
    ; Box06 - 请先选中需要编文章号的框
    if WinExist("Box06", "请先选中需要编文章号的框")
        WinClose()
    ; 配置文件错误，请与研发部联系！
    if WinExist("CActRecord ahk_class #32770 ahk_exe box06_f.exe", "配置文件错误，请与研发部联系！")
        WinClose()
    hwnd := WinActive("画框程序06版 ahk_exe box06_f.exe")
    if !hwnd
        return
    if (hwnd != LastHwnd) {
        LastHwnd := hwnd
        If WinActive("复杂画框1. 8. 1 ahk_exe box06_f.exe")
            Send "4"
    }
}
