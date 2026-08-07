#HotIf WinActive("Acrobat ahk_class AcrobatSDIWindow")
; 热键 F5：随时动态修改偏移量
F5:: {
    global PageOffset
    ib := InputBox("请输入物理页码与实际正文页码的差值:`n(实际页码 = 物理页码 - 偏移量)`n`n提示：你可以翻到正文第1页，看看左上角的物理页码是多少，比如是16，那偏移量就是15。", "设置页码偏移量", "w350 h180", PageOffset)
    if (ib.Result == "OK") {
        if IsNumber(ib.Value) {
            PageOffset := Integer(ib.Value)
            ToolTip "偏移量已更新为: " PageOffset
            SetTimer () => ToolTip(), -2000
        } else {
            MsgBox "输入无效，请输入数字！", "错误", "Iconx"
        }
    }
}
w:: Send "{PgUp}"
s:: Send "{PgDn}"
f:: {
    global PageOffset
    
    ; 1. 复制选中的文本
    A_Clipboard := ""
    Send "^c"
    if !ClipWait(1) {
        ToolTip "未检测到选中文本，请重试！"
        SetTimer () => ToolTip(), -2000
        return
    }
    
    ; 2. 获取并清理文本
    copiedText := Trim(A_Clipboard, " `t`r`n")
    copiedText := RegExReplace(copiedText, "[\r\n]+", " ")
    
    ; 3. 获取物理页数，并计算实际页数
    physicalPage := ControlGetText("Edit3", "A")
    actualPage := physicalPage
    if IsNumber(physicalPage) {
        actualPage := physicalPage - PageOffset
    }
    
    ; 4. 获取窗口标题，并用正则提取文件名
    winTitle := WinGetTitle("A")
    fileName := "目录提取"
    if RegExMatch(winTitle, "^(.*?)\.pdf", &match) {
        fileName := match[1]
    }
    
    ; 5. 拼接内容：标题 + 空格 + 实际页码
    outputLine := copiedText " " actualPage
    
    ; 6. 检查并创建保存路径
    dirPath := A_ScriptDir "\pdf"
    if !DirExist(dirPath) {
        DirCreate(dirPath)
    }
    
    ; 7. 追加写入到 txt 文件
    filePath := dirPath "\" fileName ".txt"
    FileAppend(outputLine "`n", filePath, "UTF-8")
    
    ; 8. 给予视觉反馈 (显示计算结果)
    ToolTip "已保存: " copiedText " | 物理页:" physicalPage " -> 实际页:" actualPage
    SetTimer () => ToolTip(), -2000
}
