CheckImageClass() {
    static csvPath := "D:\7103\BJ6021图像处理所需程序\0-文件夹改名\对应表.csv"
    static csvLastMod := ""
    static csvData := Map()     ; 字典，用于快速查找 (Key: 商品编码, Value: 套书列内容)
    static myGui := 0           ; 保存 GUI 对象
    static currentText := ""    ; 记录当前显示的文本，用于对比排查闪烁
    
    ; ==============================================================
    ; 1. 检查并读取 CSV 文件（如果文件修改日期发生变化，则重新读取）
    ; ==============================================================
    if FileExist(csvPath) {
        modTime := FileGetTime(csvPath, "M")
        if (modTime != csvLastMod) {
            csvLastMod := modTime
            csvData.Clear()
            
            loop read csvPath {
                if (A_Index == 1) ; 跳过 CSV 首行表头
                    continue
                    
                parts := StrSplit(A_LoopReadLine, ",")
                if (parts.Length >= 2) {
                    sku := Trim(parts[2])
                    ; 将变量名 isSet 更改为 bookSet，避免与系统内置函数冲突
                    bookSet := (parts.Length >= 3) ? Trim(parts[3]) : ""
                    if (sku != "") {
                        csvData[sku] := bookSet
                    }
                }
            }
        }
    }
    
    ; ==============================================================
    ; 2. 判断活动窗口
    ; ==============================================================
    if !WinActive("挑图 ahk_exe imageclass.exe") {
        if (myGui) {
            myGui.Hide() ; 活动窗口不是目标程序时，隐藏提示窗口
        }
        return
    }
    
    ; ==============================================================
    ; 3. 获取并验证窗口标题 (必须是有效文件路径)
    ; ==============================================================
    winTitle := WinGetTitle("A")
    
    ; 判断是否为合法路径格式 (例如 D:\... ) 并且文件真实存在
    if !RegExMatch(winTitle, "^[a-zA-Z]:\\") || !FileExist(winTitle) {
        if (myGui) {
            myGui.Hide()
        }
        return
    }
    
    ; ==============================================================
    ; 4. 提取父文件夹名称
    ; ==============================================================
    SplitPath winTitle, &fileName, &outDir
    SplitPath outDir, &parentFolder
    
    if (parentFolder == "") {
        return
    }
    
    ; ==============================================================
    ; 5. 与 CSV 数据匹配，确定要显示的文本和颜色
    ; ==============================================================
    targetText := ""
    targetColor := ""
    
    if !csvData.Has(parentFolder) {
        targetText := "CSV文件中未找到此商品编码"
        targetColor := "ffd7a7"
    } else {
        col3 := csvData[parentFolder]
        if (col3 == "") {
            targetText := "编号: " parentFolder " 套书列为空,不是套装书"
            targetColor := "51a8ff"
        } else {
            targetText := "编号: " parentFolder " 是套装书, 套装书数量是: " col3
            targetColor := "f50a0a"
        }
    }
    
    ; ==============================================================
    ; 6. 创建、更新、保持 GUI 状态
    ; ==============================================================
    guiX := A_ScreenWidth * 0.30
    
    ; 如果文本发生了改变 (或者第一次运行)
    if (currentText != targetText) {
        
        ; 销毁旧窗口重做，能实现无缝且完美的 "文本改变时自适应大小"
        if (myGui) {
            myGui.Destroy()
        }
        
        ; 创建新的 GUI：无标题栏、无关闭按钮、总在最前、不作为任务栏程序
        myGui := Gui("+AlwaysOnTop -Caption +ToolWindow")
        myGui.BackColor := "f0f0f0"
        
        ; 设置边距
        myGui.MarginX := 20
        myGui.MarginY := 10
        
        ; 居中添加文字并附带颜色
        myGui.SetFont("s15 bold", "Microsoft YaHei")
        txtCtrl := myGui.Add("Text", "Center c" targetColor, targetText)
       
        ; 显示窗口, NoActivate 防止抢夺焦点, AutoSize 自适应文字大小
        myGui.Show("NoActivate x" guiX " y0 AutoSize")
        
        ; 更新记录状态
        currentText := targetText
        
    } else {
        ; 如果显示的文字没有发生改变，只要确认 GUI 依旧是置顶显示的即可。
        ; 重复调用带有 NoActivate 的 Show 方法只会维持状态，不会引发闪烁。
        if (myGui) {
            myGui.Show("NoActivate x" guiX " y0 AutoSize")
        }
    }
}
