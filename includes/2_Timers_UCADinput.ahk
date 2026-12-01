CheckUCADInput() {
    static UCADInput_AlertShown := false, checkUCADinput_ExistGui := 0
    static checkUCADinputGui := 0, LengthStatusCtrl := 0
    global unacceptable, ProxyArray
    DetectHiddenWindows(0)
    WinClose "ahk_group WinCloselist"
    clicPid := ProcessExist("CLICImgCheck.exe")
    ucadPid := ProcessExist("UCADinput.exe")
    if (!FileExist("同步.bat") || !InStr(A_ScriptDir, "ahk"))
        unacceptable := 0
    winTitle := "UCAD-Lekkerland ahk_exe UCADinput.exe"
    if WinActive(winTitle) {
        if (undefined_A) {
            UCAD_pid := WinGetPID(winTitle)
            if WinExist("录入结果 ahk_pid " UCAD_pid) {
                WinGetPos(&OutX, &OutY, , , "录入结果 ahk_pid " UCAD_pid)
                if (OutX > 5)
                    CreateGuideLine(true, OutX + 180, OutY)
                else
                    CreateGuideLine(false)
            } else
                CreateGuideLine(false)
        } else
            CreateGuideLine(false)
    } else {
        ; 关键：窗口失去焦点立即隐藏
        CreateGuideLine(false)
    }
    DetectHiddenWindows(true)
    if (clicPid or ucadPid) {
        if (!UCADInput_AlertShown) {
            SetTimer(CheckLogtxt, 500)
            ; -------- checkUCADinput_Exist GUI --------
            if (!checkUCADinput_ExistGui
                || !WinExist("ahk_id " checkUCADinput_ExistGui.Hwnd)) {
                checkUCADinput_ExistGui := Gui("+AlwaysOnTop -Caption +ToolWindow", "检查UCADinput")
                checkUCADinput_ExistGui.BackColor := "70ACDB"
                checkUCADinput_ExistGui.SetFont("s10 c333333")
                checkUCADinput_ExistGui.AddText(, "有数据待处理")
            }
            checkUCADinput_ExistGui.Show("xCenter y0 NoActivate")
            UCADInput_AlertShown := true
        }
    } else {
        if (UCADInput_AlertShown) {
            SetTimer(CheckLogtxt, 0)
            if IsSet(checkUCADinput_ExistGui)
                checkUCADinput_ExistGui.Hide()
            ProxyArray := []
            UCADInput_AlertShown := false
        }
    }
    if WinActive("ahk_exe UCADinput.exe") {
        ; 1. 获取 Static7 文本
        try static7Text := ControlGetText("Static7", winTitle)
        catch
            exit
        ; 2. 正则匹配
        if (static7Text ~= "i)电子票据号码|票据号") {
            ; 3. 获取焦点控件（ClassNN）
            try {
                focusedCtrl := ControlGetFocus(winTitle)
                FocusedClassNN := ControlGetClassNN(focusedCtrl)
            } catch {
                exit
            }
            ; 必须是 Edit 控件
            if !InStr(FocusedClassNN, "Edit") {
                if checkUCADinputGui
                    checkUCADinputGui.Hide()
                return
            }
            ; 4. 获取文本和长度
            editText := ControlGetText(focusedCtrl, winTitle)
            textLength := StrLen(editText)
            ; 5. 长度判断
            if (textLength != 10 && textLength != 20) {
                ; 用屏幕坐标，避免偏移
                ControlGetPos(&x, &y, &w, &h, focusedCtrl, winTitle)
                WinGetPos(&winX, &winY, , , winTitle)
                displayX := winX + x
                displayY := winY + y + h + 55
                if !IsObject(checkUCADinputGui) {
                    checkUCADinputGui := Gui("+AlwaysOnTop -Caption +ToolWindow +Border")
                    checkUCADinputGui.BackColor := "58A2D5"
                    checkUCADinputGui.SetFont("s12 c333333", "Microsoft YaHei")
                    ; 关键：给宽度 + 自动换行
                    LengthStatusCtrl := checkUCADinputGui.AddText("w260 Wrap")
                }
                LengthStatusCtrl.Text := "票据号长度错误: " textLength
                ; 自动根据内容调整 GUI 大小
                checkUCADinputGui.Show(
                    "x" displayX
                    " y" displayY
                    " AutoSize NoActivate"
                )
            } else {
                if IsObject(checkUCADinputGui)
                    checkUCADinputGui.Hide()
            }
        } else {
            if IsObject(checkUCADinputGui)
                checkUCADinputGui.Hide()
        }
    } else {
        if IsObject(checkUCADinputGui) {
            checkUCADinputGui.Destroy()
            checkUCADinputGui := 0
        }
    }
}
CreateGuideLine(show, targetX := 0, targetY := 0) {
    static hGuideGui := 0
    static lastX := -9999, lastY := -9999
    DetectHiddenWindows(true)
    if (show) {
        if (!hGuideGui || !WinExist("ahk_id " hGuideGui)) {
            Guide := Gui("+AlwaysOnTop -Caption +ToolWindow")
            hGuideGui := Guide.Hwnd
            Guide.BackColor := "Red"
            lastX := -9999
        }
        if (targetX != lastX || targetY != lastY) {
            Guide := GuiFromHwnd(hGuideGui)
            Guide.Show("x" targetX " y0 w1 h" A_ScreenHeight " NoActivate")
            lastX := targetX
            lastY := targetY
        }
    } else {
        if (hGuideGui && WinExist("ahk_id " hGuideGui)) {
            style := WinGetStyle("ahk_id " hGuideGui)
            if (style & 0x10000000) { ; WS_VISIBLE
                Guide := GuiFromHwnd(hGuideGui)
                Guide.Hide()
                lastX := -9999
                lastY := -9999
            }
        }
    }
}
CheckLogtxt() {
    global Proxy1, Proxy2, Proxy3, Proxy4, Proxy5, UCADtitleTemp, QRResearchFilePath
    static lastModTime := ""
    if !FileExist(QRResearchFilePath) || (UCADtitleTemp = "") {
        return
    }
    currentModTime := FileGetTime(QRResearchFilePath, "M")
    If (currentModTime != lastModTime) {
        lastModTime := currentModTime
        try {
            fileContent := FileRead(QRResearchFilePath)
        } catch {
            ToolTip("读取文件错误: " QRResearchFilePath)
            SetTimer(() => ToolTip(), -2000)
            return
        }
        lastLine := ""
        loop parse, fileContent, "`n", "`r" {
            tempLine := Trim(A_LoopField)
            if (tempLine != "")
                lastLine := tempLine
        }
        if (lastLine == "")
            return
        ; --- 情况一 ---
        if (SubStr(lastLine, 1, 5) = "01,32") {
            Regular_Invoice := StrSplit(lastLine, ",")
            if (Regular_Invoice.Length >= 6) {
                A_Clipboard := Regular_Invoice[4]
                Proxy2 := Regular_Invoice[4]
                Proxy4_raw := Regular_Invoice[6]
                Proxy4 := StrReplace(Proxy4_raw, "-", "")  ; 去掉 -
                temp_Proxy5 := Regular_Invoice[5]
                if InStr(temp_Proxy5, ".") {
                    temp_Proxy5 := RTrim(temp_Proxy5, "0")
                    ; v2 中 SubStr(str, -1) 取最后一个字符
                    if (SubStr(temp_Proxy5, -1) = ".") {
                        ; v2 中长度参数为负数表示去掉末尾 N 个字符
                        temp_Proxy5 := SubStr(temp_Proxy5, 1, -1)
                    }
                }
                if (temp_Proxy5 = "")
                    Proxy5 := "0"
                else
                    Proxy5 := temp_Proxy5
                Proxy1 := ""
                Proxy3 := ""
                CloseViewersAndActivate()
                ToolTip("情况一：`n"
                    . "2：" Proxy2 "`n"
                    . "4：" Proxy4 "`n"
                    . "5：" Proxy5, PosX, PosY)
                SetTimer(() => ToolTip(), -5000)
            }
        }
        ; --- 情况二 ---
        else if (SubStr(lastLine, 1, 5) = "CZ-EI") {
            Fiscal_Electronic_Bill := StrSplit(lastLine, ",")
            if (Fiscal_Electronic_Bill.Length >= 6) {
                Proxy1 := Fiscal_Electronic_Bill[3]
                A_Clipboard := Fiscal_Electronic_Bill[4]
                Proxy2 := Fiscal_Electronic_Bill[4]
                Proxy3 := Fiscal_Electronic_Bill[5]
                Proxy4_raw := Fiscal_Electronic_Bill[6]
                Proxy4 := StrReplace(Proxy4_raw, "-", "")  ; 去掉 -
                temp_Proxy5 := Fiscal_Electronic_Bill[7]
                if InStr(temp_Proxy5, ".") {
                    temp_Proxy5 := RTrim(temp_Proxy5, "0")
                    if (SubStr(temp_Proxy5, -1) = ".") {
                        temp_Proxy5 := SubStr(temp_Proxy5, 1, -1)
                    }
                }
                if (temp_Proxy5 = "")
                    Proxy5 := "0"
                else
                    Proxy5 := temp_Proxy5
                CloseViewersAndActivate()
                ToolTip("情况二：`n"
                    . "1：" Proxy1 "`n"
                    . "2：" Proxy2 "`n"
                    . "3：" Proxy3 "`n"
                    . "4：" Proxy4 "`n"
                    . "5：" Proxy5, PosX, PosY)
                SetTimer(() => ToolTip(), -4500)
            }
        }
        ; --- 情况三 ---
        else if InStr(lastLine, "jsczt") {
            ; v2 RegExMatch 增加 & 输出匹配对象
            if RegExMatch(lastLine, "page/(\d{8})/(\d{10})/([a-zA-Z0-9]{6})", &match) {
                Proxy1 := match[1]
                A_Clipboard := match[2]
                Proxy2 := match[2]
                Proxy3 := match[3]
            }
            Proxy4 := ""
            Proxy5 := ""
            CloseViewersAndActivate()
            ToolTip("情况三：`n"
                . "1：" Proxy1 "`n"
                . "2：" Proxy2 "`n"
                . "3：" Proxy3, PosX, PosY)
            SetTimer(() => ToolTip(), -3500)
        }
        ; --- 情况四 ---
        else if InStr(lastLine, "hncz") {
            if RegExMatch(lastLine, "ivccode=(\d{8}).*?ivcno=(\d{10}).*?ckno=([a-zA-Z0-9]{6})", &match) {
                Proxy1 := match[1]
                A_Clipboard := match[2]
                Proxy2 := match[2]
                Proxy3 := match[3]
            }
            Proxy4 := ""
            Proxy5 := ""
            CloseViewersAndActivate()
            ToolTip("情况四：`n"
                . "1：" Proxy1 "`n"
                . "2：" Proxy2 "`n"
                . "3：" Proxy3, PosX, PosY)
            SetTimer(() => ToolTip(), -3500)
        }
        ; --- 情况五 ---
        else if (SubStr(lastLine, 1, 5) = "01,10") {
            if RegExMatch(lastLine, "^01,10,(\d{12}),(\d{8}),([\d\.]+),(\d{8}),(\d{20}),", &match) {
                Proxy1 := match[1]
                A_Clipboard := match[2]
                Proxy2 := match[2]
                temp_Proxy5 := match[3]
                Proxy4 := match[4]
                Proxy3 := match[5]
                if InStr(temp_Proxy5, ".") {
                    temp_Proxy5 := RTrim(temp_Proxy5, "0")
                    if (SubStr(temp_Proxy5, -1) = ".") {
                        temp_Proxy5 := SubStr(temp_Proxy5, 1, -1)
                    }
                }
                if (temp_Proxy5 = "")
                    Proxy5 := "0"
                else
                    Proxy5 := temp_Proxy5
                CloseViewersAndActivate()
                ToolTip("情况五：`n"
                    . "1：" Proxy1 "`n"
                    . "2：" Proxy2 "`n"
                    . "3：" Proxy3 "`n"
                    . "4：" Proxy4 "`n"
                    . "5：" Proxy5, PosX, PosY)
                SetTimer(() => ToolTip(), -3500)
            }
        }
        ; --- 未匹配 ---
        else {
            Proxy1 := ""
            Proxy2 := ""
            Proxy3 := ""
            Proxy4 := ""
            Proxy5 := ""
            ToolTip("未匹配到有效信息，内容是：`n`n" lastLine, PosX, PosY)
            SetTimer(() => ToolTip(), -3500)
        }
    }
}
