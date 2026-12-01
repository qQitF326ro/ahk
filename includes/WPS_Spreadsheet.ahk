#HotIf WinActive("ahk_class XLMAIN")
CapsLock:: {
    A_Clipboard := ""
    Send("^c")
    sleep(100)
    If WinExist("ahk_class CabinetWClass") {
        WinActivate
        If WinWaitActive("ahk_class CabinetWClass") {
            sleep(10)
            Pathswitching()
        }
    }
}

!z::
{
    try {
        xl := ComObjActive("Excel.Application")
        target := xl.ActiveCell
        ; 防止第一行越界
        if (target.Row <= 1)
            return
        ; 获取上一行相同列的单元格
        source := target.Offset(-1, 0)
        ; 复制内容、公式及格式
        ; source.Copy(target)
        ; 复制单元格的值
        target.Value2 := source.Value2
        ; 复制公式
        ; target.Formula := source.Formula
    } catch as e {
        ToolTip("Excel COM 操作失败: " e.Message)
        SetTimer(() => ToolTip(), -2000)
    }
}

!f:: {
    ; 1. 获取粘贴板内容
    clipContent := A_Clipboard
    
    ; 2. 检查是否为空
    if (clipContent = "") {
        ToolTip("Clipboard 内容为空")
        SetTimer(() => ToolTip(), -2000)
        return
    }
    
    ; 3. 处理剪贴板：按换行符拆分，去除首尾空白，存入数组
    lines := StrSplit(clipContent, "`n", "`r")
    validLines := []
    
    for line in lines {
        cleanLine := Trim(line, " `t")
        if (cleanLine != "") {
            validLines.Push(cleanLine)
        }
    }
    
    if (validLines.Length = 0) {
        MsgBox("剪贴板中没有有效的文本行！", "提示", "Icon!")
        return
    }
    
    ; 4. 提示输入需筛选的列
    ib := InputBox("请输入需筛选的列 (支持数字例如 4，或字母例如 D, AC):", "列筛选", "w300 h130")
    if (ib.Result != "OK" || ib.Value = "")
        return
        
    colInput := Trim(ib.Value, " `t")
    colNum := ColToNum(colInput)
    
    if (colNum < 1) {
        MsgBox("输入的列号无效！", "错误", "Iconx")
        return
    }
    
    ; 5. 获取 WPS COM 对象
    xl := ""
    progIDs := [
        "KET.Application", 
        "KET.Application.9", 
        "Excel.Application", 
        "Excel.Application.12", 
        "Excel.Application.11"
    ]
    
    for id in progIDs {
        try {
            xl := ComObjActive(id)
            break
        }
    }
    
    if (xl = "") {
        MsgBox("无法获取 WPS COM 对象，请检查权限。", "COM 错误")
        return
    }
    
    ; 6. 执行 AutoFilter 筛选 (支持多条件筛选)
    try {
        sht := xl.ActiveSheet
        rng := sht.UsedRange
        
        ; 计算 Field 偏移量
        startCol := rng.Column
        fieldIndex := colNum - startCol + 1
        
        if (fieldIndex < 1 || fieldIndex > rng.Columns.Count) {
            MsgBox("指定的列超出了当前表格已使用的数据范围！", "提示", "Icon!")
            return
        }
        
        ; 取消现有的筛选（重置状态）
        if sht.AutoFilterMode
            sht.AutoFilterMode := 0 
        
        ; --- 核心筛选逻辑：区分单行和多行 ---
        if (validLines.Length == 1) {
            ; 只有一条数据时，强制完全匹配
            rng.AutoFilter(fieldIndex, "=" . validLines[1])
        } 
        else {
            ; 有多条数据时，构建 COM 专用的 SafeArray 字符串数组 (VT_BSTR = 8)
            safeArr := ComObjArray(8, validLines.Length)
            Loop validLines.Length {
                ; SafeArray 的索引是从 0 开始的
                safeArr[A_Index - 1] := validLines[A_Index]
            }
            
            ; AutoFilter(Field, Criteria1, Operator)
            ; Operator := 7 (对应 xlFilterValues)，它会自动对数组内的所有项进行完全匹配
            rng.AutoFilter(fieldIndex, safeArr, 7)
        }
        
    } catch as err {
        MsgBox("执行筛选时发生错误:`n" err.Message, "错误", "Iconx")
    }
}
#HotIf
; ==========================================
; 辅助函数: 字母/数字列号转换
; ==========================================
ColToNum(Col) {
    if IsInteger(Col)
        return Integer(Col)
        
    Col := StrUpper(Col)
    val := 0
    Loop Parse, Col {
        if (Ord(A_LoopField) < 65 || Ord(A_LoopField) > 90)
            return 0 
        val := val * 26 + (Ord(A_LoopField) - 64)
    }
    return val
}
