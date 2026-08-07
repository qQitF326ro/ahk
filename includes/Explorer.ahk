#HotIf WinActive("ahk_class CabinetWClass") And IsFocusedControl("DirectUIHWND3")
^v:: RoboCopyFile()
#HotIf WinActive("ahk_class CabinetWClass")
RButton:: Gesture.Trigger("Explorer")
Esc:: Send "^w"
!1:: Send("^+n")
!a:: RunEmEditorOpenFile()
!d:: OpenPhotoByPhotoViewer()
!e:: A_Clipboard := WinGetTitle()
!f:: EverythingSearch()
!k:: MoveEvenNumberedFiles()
!s:: CopySelectedFilePaths()
!w:: OpenFileByExt()
!WheelDown:: Send("{End}")
!WheelUp:: Send("{Home}")
+WheelDown:: Send("+{End}")
+WheelUp:: Send("+{Home}")
^!s::Swap_FileNames()
F1:: Send("{F2}")
F8:: IsFileLocked()
MButton:: ShowFolderSpaceInfo()
XButton2:: SendEvent("!{Up}")
!x:: Send("^{Tab}")
!z:: Send("^+{Tab}")
F4:: {
    Send "^l"
    Sleep 10
    Send "{End}"
}
#HotIf
RoboCopyFile() {
    ExplorerHWND := WinGetID("A")
    oneGB := 1024 * 1024 * 1024
    ; 1. 获取目标路径
    targetDir := GetExplorerPath()
    if (targetDir == "") {
        Send "^v"
        ControlSend "^v", "DirectUIHWND3", ExplorerHWND
        return
    }
    ; 2. 获取并清洗剪贴板数据
    rawClip := A_Clipboard
    if (rawClip == "")
        return
    ; 将剪贴板路径放入数组并进行排序
    fileList := []
    Loop parse, rawClip, "`n", "`r" {
        cleanPath := Trim(A_LoopField, ' "')
        if (cleanPath != "" && FileExist(cleanPath))
            fileList.Push(cleanPath)
    }
    if (fileList.Length == 0) {
        Send "^v"
        return
    }
    ; --- 排序逻辑 (字母/数字升序) ---
    ; 将数组重新组合为字符串利用 AHK 内置 Sort 函数
    tmpStr := ""
    for path in fileList
        tmpStr .= path "`n"
    tmpStr := Sort(Trim(tmpStr, "`n"), "CL") ; C:区分大小写(可选), L:逻辑排序(按数字大小)
    sortedPaths := StrSplit(tmpStr, "`n")
    ; 3. 预判：同盘符或同路径
    SplitPath(sortedPaths[1], , &firstSourceDir)
    sourceVol := GetVolumeKey(firstSourceDir)
    targetVol := GetVolumeKey(targetDir)
    ; 如果是同一个盘符，或者源和目标路径相同 -> 直接系统粘贴
    if (sourceVol != "" && sourceVol = targetVol) || (firstSourceDir = targetDir) {
        Send "^v"
        ToolTip "同一个盘符直接粘贴"
        SetTimer () => ToolTip(), -2000
        return
    }
    ; 4. 跨盘符情况：统计大小
    ToolTip "正在统计跨盘文件大小..."
    totalSize := 0
    for filePath in sortedPaths {
        attr := FileExist(filePath)
        if InStr(attr, "D") {
            Loop Files, filePath "\*.*", "R"
                totalSize += A_LoopFileSize
        } else {
            totalSize += FileGetSize(filePath)
        }
    }
    ToolTip
    ; 5. 判定大小是否满足 Robocopy 条件
    if (totalSize < oneGB) {
        Send "^v"
        ToolTip "文件大小: " Round(totalSize / 1024 / 1024, 2) "MB"
        SetTimer () => ToolTip(), -2000
        return
    }
    ; 6. 执行 Robocopy 逻辑 (针对大文件/文件夹)
    isMove := (GetDropEffect() == "move")
    statusMsg := (isMove ? "移动" : "复制") " (总计: " Round(totalSize / 1024 / 1024 / 1024, 2) " GB)"
    baseOptions := "/W:20 /J /MT:10"
    ; ===== 生成 bat 文件 =====
    batFile := A_Temp "\robocopy_" A_TickCount ".bat"
    batContent := "@echo off`r`n"
    batContent .= "chcp 936 >nul`r`n"  ; 关键：GB2312
    for filePath in sortedPaths {
        SplitPath(filePath, &fileName, &fileDir)
        attr := FileExist(filePath)
        if InStr(attr, "D") {
            moveOpt := isMove ? " /MOVE" : ""
            cmd := 'robocopy "' filePath '" "' targetDir '\' fileName '" /E ' baseOptions moveOpt
        } else {
            moveOpt := isMove ? " /MOV" : ""
            cmd := 'robocopy "' fileDir '" "' targetDir '" "' fileName '" ' baseOptions moveOpt
        }
        batContent .= cmd "`r`n"
    }
    ; ===== 最后一行：通知 =====
    notifyMsg := 'Autohotkey ' . statusMsg
    batContent .= 'python "D:\7103\通知.py" "' notifyMsg '"`r`n'
    ; ===== 写入 GB2312 编码 =====
    file := FileOpen(batFile, "w", "CP936")
    file.Write(batContent)
    file.Close()
    ; ===== 执行（非阻塞）=====
    ToolTip "Robocopy 正在" statusMsg "..."
    SetTimer () => ToolTip(), -5000
    ; Run_AsUser('cmd /c "' batFile '"')
    Run_AsUser(A_ComSpec, '/k "' batFile '"')
}
#HotIf
; 判断焦点是否在文件列表区域
IsFocusedControl(targetClassNN) {
    try {
        focusedChild := ControlGetFocus("A")
        return focusedChild && ControlGetClassNN(focusedChild) == targetClassNN
    }
    return false
}
; 检测剪贴板是复制还是剪切 (1=复制, 2=剪切)
GetDropEffect() {
    uFormat := DllCall("RegisterClipboardFormat", "Str", "Preferred DropEffect")
    if !DllCall("IsClipboardFormatAvailable", "UInt", uFormat)
        return "copy"
    if !DllCall("OpenClipboard", "Ptr", 0)
        return "copy"
    hData := DllCall("GetClipboardData", "UInt", uFormat, "Ptr")
    if !hData {
        DllCall("CloseClipboard")
        return "copy"
    }
    pData := DllCall("GlobalLock", "Ptr", hData, "Ptr")
    effect := NumGet(pData, 0, "UChar")
    DllCall("GlobalUnlock", "Ptr", hData)
    DllCall("CloseClipboard")
    return (effect == 2) ? "move" : "copy"
}
GetVolumeKey(path) {
    ; UNC 路径：\\server\share\xxx → 只取 \\server
    if RegExMatch(path, "^\\\\([^\\]+)", &m) {
        return "\\" StrLower(m[1])   ; 统一小写避免大小写问题
    }
    ; 本地盘符：C:\xxx
    else if RegExMatch(path, "^[A-Za-z]:") {
        return StrUpper(SubStr(path, 1, 2))  ; C:
    }
    return ""
}


Swap_FileNames() {
    files := GetSelectedFiles()
    if (files.Length != 2)
    {
        MsgBox "请只选择两个文件"
        return
    }
    py := A_ScriptDir "\swap_names.py"
    f1 := files[1]
    f2 := files[2]
    cmd := 'python "' py '" "' f1 '" "' f2 '"'
    RunWait cmd, , "Hide"
    ToolTip "文件名交换完成"
    SetTimer () => ToolTip(), -1500
}
RunEmEditorOpenFile() {
    files := GetSelectedFiles()
    if (files.Length = 0)
        return
    for filePath in files {
        ; 跳过文件夹，只打开文件
        if !DirExist(filePath) && FileExist(filePath) {
            ; Run '"' EmEditorPath '" "' filePath '"'
            Run_AsUser(EmEditorPath, filePath)
            Sleep 100
        }
    }
}
CopySelectedFilePaths() {
    files := GetSelectedFiles()
    if (files.Length = 0) {
        ToolTip "未选中文件"
        SetTimer () => ToolTip(), -1000
        return
    }
    ; 拼接为一行一个
    text := ""
    for f in files {
        text .= f "`n"
    }
    ; 去掉最后一个换行
    text := RTrim(text, "`n")
    A_Clipboard := text
    ToolTip "已复制 " files.Length " 个文件路径"
    SetTimer () => ToolTip(), -1000
}
OpenPhotoByPhotoViewer() {
    KeyWait("Alt")
    A_Clipboard := ""
    Click()
    Sleep 50
    files := GetSelectedFiles()
    if (files.Length > 0) {
        filePath := files[1]
        if filePath ~= "i)\.(jpg|jpeg|png|bmp|gif)$"
            Run("rundll32.exe `"" A_ProgramFiles "\Windows Photo Viewer\PhotoViewer.dll`", ImageView_Fullscreen " filePath)
    }
}
ShowFolderSpaceInfo() {
    current_path := GetExplorerPath()
    if (current_path == "")
        return
    try {
        ; 获取总空间和剩余空间 (单位: MB)
        total_mb := DriveGetCapacity(current_path)
        free_mb := DriveGetSpaceFree(current_path)
        if (total_mb == "") {
            ToolTip("无法获取该路径的空间信息。")
        } else {
            ; 转换为 GB 并保留两位小数
            total_gb := Round(total_mb / 1024, 2)
            free_gb := Round(free_mb / 1024, 2)
            used_gb := Round((total_mb - free_mb) / 1024, 2)
            usage_percent := Round(((total_mb - free_mb) / total_mb) * 100, 1)
            ; 组合显示文本
            info := "路径信息:`n"
            info .= "路径: " . current_path . "`n`n"
            info .= "总容量: " . total_gb . " GB`n"
            info .= "可用空间: " . free_gb . " GB`n"
            info .= "已用空间: " . used_gb . " GB (" . usage_percent . "%)"
            A_Clipboard := current_path
            ToolTip(info)
        }
    } catch as e {
        ToolTip("获取空间失败: " . e.Message)
    }
    ; 3秒后自动关闭 ToolTip
    SetTimer () => ToolTip(), -3000
}
EverythingSearch() {
    current_path := GetExplorerPath()
    if (current_path = "")
        return
    Run_AsUser(EverythingPath, '-path "' . current_path . '"')
}
OpenFileByExt() {
    global psExe
    selectedFiles := GetSelectedFiles()
    if (selectedFiles.Length = 0) {
        ToolTip("没有选中任何文件")
        SetTimer(() => ToolTip(), -1500)
        return
    }
    imageParams := ""
    pyScripts := []
    for index, filePath in selectedFiles {
        SplitPath(filePath, , &dir, &ext)
        if (ext ~= "i)^(jpg|jpeg|png|tif|psd)$") {
            imageParams .= "`"" filePath "`" "
        }
        else if (ext ~= "i)^py$") {
            pyScripts.Push({ path: filePath, dir: dir })
        }
    }
    ; --- 修正后的 Python 处理部分 ---
    for index, pyObj in pyScripts {
        tmpPath := pyObj.path
        tmpDir := pyObj.dir
        ; Run(A_ComSpec " /k python `"" tmpPath "`"", tmpDir)
        Run_AsUser(A_ComSpec, '/k python "' tmpPath '"', tmpDir)
    }
    ; --- Photoshop 处理部分 ---
    if (imageParams != "") {
        if FileExist(psExe) {
            Run_AsUser(psExe, imageParams)
            Sleep(1000)
            if WinWaitActive("ahk_class Photoshop", , 2)
                WinActivate
            else {
                return
            }
        } else {
            MsgBox("找不到 Photoshop 程序。", "错误", 16)
        }
    }
}
MoveEvenNumberedFiles() {
    srcDir := GetExplorerPath()
    if !srcDir || !DirExist(srcDir)
    {
        ToolTip("无法获取当前文件夹路径")
        SetTimer(() => ToolTip(), -1500)
        return
    }
    ;-----------------------------------------
    ; 收集 JPG / PDF 文件
    ;-----------------------------------------
    files := []
    Loop Files srcDir "\*.*", "F"
    {
        ext := StrLower(A_LoopFileExt)
        if (ext = "jpg" || ext = "pdf")
            files.Push(A_LoopFileFullPath)
    }
    if (files.Length = 0)
    {
        ToolTip("无需要处理的 JPG 或 PDF 文件")
        SetTimer(() => ToolTip(), -1500)
        return
    }
    ;-----------------------------------------
    ; 输入页码区间
    ;-----------------------------------------
    ib := InputBox(
        "输入需要移动偶数页的区间（例如 7-20）"
        , "移动偶数页"
    )
    if (ib.Result != "OK")
        return
    txt := Trim(ib.Value)
    if !RegExMatch(txt, "^(\d+)-(\d+)$", &m)
    {
        MsgBox("格式错误，应为：7-20")
        return
    }
    startNum := Integer(m[1])
    endNum := Integer(m[2])
    if (startNum > endNum)
    {
        t := startNum
        startNum := endNum
        endNum := t
    }
    ;-----------------------------------------
    ; 目标目录规则
    ;-----------------------------------------
    currFolder := ""
    SplitPath(srcDir, &currFolder)
    parentDir := ""
    SplitPath(srcDir, , &parentDir)
    parentFolder := ""
    SplitPath(parentDir, &parentFolder)
    baseDest := A_ScriptDir "\偶数页\" currFolder
    if DirExist(baseDest)
        destDir := A_ScriptDir "\偶数页\" currFolder "_" parentFolder
    else
        destDir := baseDest
    DirCreate(destDir)
    ;-----------------------------------------
    ; 移动偶数页
    ;-----------------------------------------
    movedCount := 0
    skipCount := 0
    for file in files
    {
        SplitPath(file, &name)
        ;文件名前4位数字作为编号
        if !RegExMatch(name, "^(\d{4})", &m2)
            continue
        pageNum := Integer(m2[1])
        ;必须在区间内
        if (pageNum < startNum || pageNum > endNum)
            continue
        ;仅偶数
        if Mod(pageNum, 2) != 0
            continue
        destFile := destDir "\" name
        ;避免覆盖
        if FileExist(destFile)
        {
            skipCount++
            continue
        }
        try
        {
            FileMove(file, destFile)
            movedCount++
        }
        catch Error as e
        {
            MsgBox("移动失败:`n" file "`n`n" e.Message)
        }
    }
    MsgBox(
        "完成" "`n`n"
        "已移动：" movedCount " 个文件`n"
        "跳过重名：" skipCount " 个"
    )
}
IsFileLocked() {
    selectedPaths := GetSelectedFiles()
    if (selectedPaths.Length == 0) {
        return
    }
    ; 构建多目标或单目标的 handle 查询命令行参数
    ; handle.exe 支持传入路径，多路径通过空格分隔且需加引号
    cmdArgs := ""
    for path in selectedPaths {
        cmdArgs .= ' "' path '"'
    }
    ; /K 参数可以让 cmd 窗口在命令执行完毕后保持打开状态
    execCmd := A_ComSpec ' /K "handle.exe' cmdArgs '"'
    if A_IsAdmin {
        Run(execCmd)
    } else {
        Run('*RunAs ' execCmd)
    }
}
