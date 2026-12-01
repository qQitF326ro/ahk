#HotIf WinActive("ahk_class Photoshop")
F1:: Send("^+{F12}")
~LButton::
{
    MouseGetPos &startX, &startY
    KeyWait "LButton"
    MouseGetPos &endX, &endY
    dx := Abs(endX - startX)
    dy := Abs(endY - startY)
    dist := Sqrt((endX - startX) ** 2 + (endY - startY) ** 2)
    if (dist > 200)
    {
        Try {
            txt := WinGetText("A")
        } Catch {
            Exit
        }
        if InStr(txt, "拉直图层")
            Send("^+{F3}")
    }
}
x:: ControlSend "{Esc}"
a & LButton:: Send("^0")
a & RButton:: Send("^1")
a & f:: Send("^+{F3}")
a & d:: WinActivate("ahk_class CabinetWClass")
a & w:: Send("^{F2}")
a & t:: Send("^+{F5}")
a & c:: Send("^+{F6}")
a & e:: Send("^+{F7}")
a & s:: Send("^+{F8}")
;~Space & a::SaveJpgWithSuffix("01")
;~Space & s::SaveJpgWithSuffix("02")
;~Space & d::SaveJpgWithSuffix("03")
;~Space & f::SaveJpgWithSuffix("04")
;~Space & q::SaveJpgWithSuffix("05")
;~Space & w::SaveJpgWithSuffix("06")
;~Space & e::SaveJpgWithSuffix("07")
;~Space & r::SaveJpgWithSuffix("08")
;~Space & 1::SaveJpgWithSuffix("09")
;~Space & 2::SaveJpgWithSuffix("10")
;~Space & 3::SaveJpgWithSuffix("11")
;~Space & 4::SaveJpgWithSuffix("12")
MButton:: {
    MouseGetPos(&mx, &my)
    click "140, 45"
    sleep 500
    click "242, 45"
    sleep 500
    Send "{enter}"
    Click(mx, my, 0)
}
XButton2:: Send("^z")
:*:ww:: {
    Title := WinGetTitle()
    If !InStr(Title, "*") {
        KeyWait "w"
        Send "^w"
    }
}
!q:: LevelsSampleAtCursor(322, 180)
; !q:: LevelsSampleAtCursor(330, 156)
!w:: LevelsSampleAtCursor(390, 180)
; !w:: LevelsSampleAtCursor(380, 156)
LevelsSampleAtCursor(x, y) {
    CoordMode("Mouse", "Screen")
    MouseGetPos(&originalX, &originalY)
    Send("^l")
    if !WinWaitActive("色阶", , 2)
        return
    CoordMode("Mouse", "Client")
    Click(x, y)
    Sleep(150)
    CoordMode("Mouse", "Screen")
    Click(originalX, originalY)
}

CapsLock::PhotoshopFillDialog("Wht ")
Tab::PhotoshopFillDialog("CntA")


!a::
{
    SetControlDelay 100
    propWin := "属性 ahk_class #32770"
    if !WinExist(propWin)
    {
        ToolTip "未找到 JPG 属性窗口"
        SetTimer () => ToolTip(), -1500
        return
    }
    fullText := ListViewGetContent("", "SysListView321", "属性 ahk_class #32770")
    if RegExMatch(fullText, "水平分辨率\s*[\r\n\t ]*.*?(\d+)\s*dpi", &m2)
    {
        dpi := m2[1]
    }
    else if RegExMatch(fullText, "垂直分辨率\s*[\r\n\t ]*.*?(\d+)\s*dpi", &m2)
    {
        dpi := m2[1]
    }
    ; 打开图像大小
    Send "!^i"
    WinWait "图像大小 ahk_class PSFloatC", , 2
    sizeWin := "图像大小 ahk_class PSFloatC"
    Sleep 100
    ; 取消勾选重新采样
    IsEnabled := ControlGetEnabled("ComboBox5", sizeWin)
    If IsEnabled {
        Send "!s"
    }
    Sleep 50
    ; 分辨率输入框（通常 Edit3）
    try ControlSetText("", "Edit3", sizeWin)
    try EditPaste(dpi, "Edit3", sizeWin)
    ; 确定
    Send "{Enter}"
    ToolTip "已修改图像dpi：" dpi
    SetTimer () => ToolTip(), -1500
}
!s::
{
    SetControlDelay 100
    KeyWait "alt"
    Sleep 50
    propWin := "属性 ahk_class #32770"
    if !WinExist(propWin)
    {
        ToolTip "未找到 JPG 属性窗口"
        SetTimer () => ToolTip(), -1500
        return
    }
    ; 获取属性窗口分辨率
    fullText := ListViewGetContent("", "SysListView321", propWin)
    width := ""
    height := ""
    Sleep 100
    if RegExMatch(fullText, "分辨率\s*[\r\n\t ]*.*?(\d+)\s*x\s*(\d+)", &m1)
    {
        width := m1[1]
        height := m1[2]
    }
    if (width = "" || height = "")
    {
        MsgBox "未能从属性窗口读取宽高"
        return
    }
    ; 打开 Photoshop 图像大小
    Send "!^i"
    Sleep 50
    sizeWin := "图像大小 ahk_class PSFloatC"
    If !WinWait(sizeWin, , 2) {
        Exit
    }
    Sleep 50
    ; 勾选重新采样
    IsEnabled := ControlGetEnabled("ComboBox5", sizeWin)
    If !IsEnabled {
        Send "!s"
        Sleep 50
        Send "!1"
    }
    Sleep 50
    ; 单位改为像素（第二项）
    try ControlChooseIndex(2, "ComboBox2", sizeWin)
    ; 宽高输入
    Send "!d"
    Sleep 50
    try EditPaste(width, "Edit1", sizeWin)
    Sleep 50
    Send "!g"
    Sleep 50
    try EditPaste(height, "Edit2", sizeWin)
    Sleep 50
    ; 确定
    Send "{Enter}"
    ToolTip "已调整图像大小：" width " × " height
    SetTimer () => ToolTip(), -2000
}

!d::
{
    SetControlDelay 100
    KeyWait "alt"
    Sleep 50
    propWin := "属性 ahk_class #32770"
    if !WinExist(propWin)
    {
        ToolTip "未找到 JPG 属性窗口"
        SetTimer () => ToolTip(), -1500
        return
    }
    ; 获取属性窗口分辨率
    fullText := ListViewGetContent("", "SysListView321", propWin)
    width := ""
    height := ""
    Sleep 100
    if RegExMatch(fullText, "分辨率\s*[\r\n\t ]*.*?(\d+)\s*x\s*(\d+)", &m1)
    {
        width := m1[1]
        height := m1[2]
    }
    if (width = "" || height = "")
    {
        MsgBox "未能从属性窗口读取宽高"
        return
    }
    ; 打开 Photoshop 图像大小
    ; Send "!^i"
    Send "!^c"
    Sleep 50
    If !WinWait("画布大小 ahk_class PSFloatC", , 2) {
        Exit
    }
    Sleep 50
    sizeWin := "画布大小 ahk_class PSFloatC"
    ; 勾选重新采样
;    IsEnabled := ControlGetEnabled("ComboBox5", sizeWin)
;    If !IsEnabled {
;        Send "!s"
;    }
    Sleep 50
    ; 单位改为像素（第二项）
    try ControlChooseIndex(2, "ComboBox1", sizeWin)
    try ControlChooseIndex(2, "ComboBox2", sizeWin)
    ; 宽高输入
    Sleep 50
    ControlSetText("", "Edit1", sizeWin)
    Sleep 20
    ControlSetText("", "Edit2", sizeWin)
    Sleep 20
    try EditPaste(width, "Edit1", sizeWin)
    try EditPaste(height, "Edit2", sizeWin)
    ; 确定
    Send "{Enter}"
    ToolTip "已调整画布大小：" width " × " height
    SetTimer () => ToolTip(), -2000
}
; #HotIf WinActive("ahk_class Photoshop", , "预览")
Esc:: {
    Title := WinGetTitle("ahk_class Photoshop")
    If InStr(Title, "预览") {
        ControlSend "{Esc}"
        Exit
    }
    If WinExist("ACDSee") or WinExist("ahk_exe imageclass.exe") {
        SaveAndClose()
        Exit
    }
    ControlSend "{F4}", , "ahk_class Photoshop"
    If WinWait("Adobe Photoshop ahk_class Photoshop", , 1) {
        sleep 20
        WinMinimize
        If WinExist("ahk_class XLMAIN") {
            WinActivate
            sleep 200
            WinMinimize("ahk_class CabinetWClass")
        }
    }
}
SaveAndClose() {
    ; 1. 发送保存指令
    Send("^s")
    ; 2. 循环检查 "JPEG 选项" 窗口是否存在
    ; 设置最大尝试次数，例如 20次 * 50ms = 1000ms (1秒)
    ; 如果 1 秒内没出现，脚本会认为本次保存不需要手动确认
    isJpgDialogFound := false
    Loop 20 {
        if WinExist("JPEG 选项 ahk_class PSFloatC") {
            ; 找到窗口，立即点击 Button4 (确定)
            ; Try ControlClick("Button4")
            ; ControlSend("{Enter}", , "JPEG 选项 ahk_class PSFloatC")
            Try PostMessage(0x00F5, 0, 0, "Button4") ; WM_COMMAND ID=1
            ; 等待窗口彻底消失，防止下一步 ^w 冲突
            WinWaitClose("JPEG 选项 ahk_class PSFloatC", , 1)
            isJpgDialogFound := true
            break
        }
        Sleep(50) ; 间隔50毫秒
    }
    ; 3. 关闭当前图像 (Ctrl+W)
    ; 如果刚才处理过弹窗，稍微多等一下下确保磁盘写入开始
    if (isJpgDialogFound) {
        Sleep(150)
    } else {
        Sleep(100) ; 即使没弹窗也给 PS 一点反应时间
    }
    Send("^w")
    ; 4. 安全检查：如果按完 Ctrl+W 弹出了“是否保存更改”的提醒（说明保存失败了）
    ; 这种情况通常出现在文件被占用或保存未成功时，在这里可以做一个简单的处理
    if WinWait("Adobe Photoshop ahk_class #32770", "存储", 0.3) {
        ; 如果需要自动确认保存可以 Send("y")，这里留白由人工干预更安全
        return
    }
    If WinWaitActive("Adobe Photoshop ahk_class Photoshop", , 1) {
        Sleep(300)
        WinMinimize
    }
    Try ControlSend "{Enter}", , "ACDSee"
}
SaveJpgWithSuffix(suffix) {
    ; =============================
    ; 1. 获取 Photoshop 标题
    ; =============================
    psHwnd := WinGetID("A")
    title := WinGetTitle(psHwnd)
    ; =============================
    ; 2. 提取前8位数字日期
    ; =============================
    if !RegExMatch(title, "^\D*(\d{8})", &m) {
        MsgBox "未能从标题提取前8位日期:`n" title
        return false
    }
    datePart := m[1]
    newName := datePart suffix
    ; =============================
    ; 3. 触发另存为
    ; =============================
    Send "^+s"
    if !WinWait("另存为 ahk_class #32770", , 3) {
        return false
    }
    saveWin := WinGetID("另存为 ahk_class #32770")
    ; =============================
    ; 4. 修改文件名
    ; =============================
    editCtrl := "Edit1"
    ControlSetText newName, editCtrl, saveWin
    Sleep 100
    ; =============================
    ; 5. 循环确认文本是否写入成功
    ; =============================
    ok := false
    Loop 20 {
        currentText := ControlGetText(editCtrl, saveWin)
        if (currentText = newName) {
            ok := true
            break
        }
        Sleep 50
    }
    if !ok {
        MsgBox "文件名写入失败:`n目标: " newName "`n实际: " currentText
        return false
    }
    ; =============================
    ; 6. 点击 保存(&S)
    ; =============================
    ; ControlClick "Button12", saveWin
    btnHwnd := ControlGetHwnd("Button12", saveWin)
    PostMessage 0x201, 1, 0, btnHwnd ; WM_LBUTTONDOWN
    PostMessage 0x202, 0, 0, btnHwnd ; WM_LBUTTONUP
    ; =============================
    ; 7. 等待 JPEG 选项
    ; =============================
    if !WinWait("JPEG 选项 ahk_class PSFloatC", , 2) {
        return false
    }
    jpgWin := WinGetID("JPEG 选项 ahk_class PSFloatC")
    ; ControlSetText "", editCtrl, jpgWin
    EditPaste "12", editCtrl, jpgWin
    ; =============================
    ; 8. 点击 确定
    ; =============================
    ; ControlClick "Button4", jpgWin
    jpgBtn := ControlGetHwnd("Button4", jpgWin)
    PostMessage 0x201, 1, 0, jpgBtn
    PostMessage 0x202, 0, 0, jpgBtn
    return true
}
#HotIf WinActive("亮度/对比度 ahk_class PSFloatC")
f:: Send("!a")
#HotIf WinActive("ahk_class Photoshop") And MouseIsOver("Static")
WheelUp:: Send("^{NumpadAdd}")
WheelDown:: Send("^{NumpadSub}")
RButton:: {
    SendMode "Event"
    SetKeyDelay 20, 10
    Send "{Space down}"
    Sleep 50
    Send "{Click down}"
    KeyWait "RButton"
    Send "{Click up}"
    Sleep 40
    Send "{Space up}"
}
#HotIf
MouseIsOver(Cls) {
    if (undefined_B)
        return false
    MouseGetPos , , , &hControl
    return InStr(hControl, Cls)
}
#HotIf WinActive("Adobe Photoshop ahk_class Photoshop")
^c:: {
    OutputVar := A_Clipboard
    Send("^o")
    if WinWait("打开 ahk_class #32770", , 3)
        Exit
    Sleep(200)
    ControlSetText(OutputVar, "Edit1")
    ; Send("{text}" OutputVar_txt)
    Sleep(100)
    ControlFocus("Edit1", "打开 ahk_exe Photoshop.exe")
    Sleep(200)
    ControlFocus("DirectUIHWND2", "打开 ahk_exe Photoshop.exe")
}

/*
 * @returns 0=成功，1=参数错误，20=Photoshop 未激活，
 *          21=填充窗口未出现，23=模式选择失败，
 *          24=窗口未关闭，25=控件异常。
*/
PhotoshopFillDialog(fillType) {
    if !(fillType = "Wht " || fillType = "CntA")
        return 1

    try {
        if !WinActive("ahk_class Photoshop")
            return 20

        Send("{Delete}")
        fillHwnd := WinWaitActive("ahk_class PSFloatC", , 0.5)
        if !fillHwnd
            return 21

        winTitle := "ahk_id " fillHwnd

        ; Photoshop 自绘 ComboBox 的文本无法可靠读取，只能使用数值索引。
        targetIndex := fillType = "Wht " ? 11 : 5
        ControlChooseIndex(targetIndex, "ComboBox1", winTitle)
        selectedIndex := ControlGetIndex("ComboBox1", winTitle)

        if selectedIndex != targetIndex {
            if WinActive(winTitle)
                Send("{Esc}")
            return 23
        }

        Send("{Enter}")
        if WinWaitClose(winTitle, , 1)
            return 0

        ; 某些 CC 2015 版本不会把 Enter 传给默认按钮，补一次“确定”按钮点击。
        try ControlClick("Button1", winTitle)
        if WinWaitClose(winTitle, , 1)
            return 0

        return 24
    }
    catch {
        if WinExist("ahk_class PSFloatC") && WinActive("ahk_class PSFloatC")
            Send("{Esc}")
        return 25
    }
}
