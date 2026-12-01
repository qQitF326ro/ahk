#HotIf WinActive("ahk_class CabinetWClass") And IsFocusedControl("DirectUIHWND3")
; ^v::SmartPaste()
#HotIf WinActive("ahk_class CabinetWClass")
Esc:: Send "^w"
!1:: Send("^+n")
Tab:: Pathswitching()
!d:: OpenPhotoByPhotoViewer()
!e:: A_Clipboard := WinGetTitle()
!f:: EverythingSearch()
!k:: MoveEvenNumberedFiles()
!q::ModifySelectedFilesLastWriteTime()
!s:: CopySelectedFilePaths()
!a::OpenSelectedFiles("editPy")
!WheelDown:: Send("{End}")
!WheelUp:: Send("{Home}")
+WheelDown:: Send("+{End}")
+WheelUp:: Send("+{Home}")
^!s::Swap_FileNames()
F1:: Send("{F2}")
F8:: IsFileLocked()
MButton:: ShowFolderSpaceInfo()
XButton2:: SendEvent("!{Up}")
;!x:: Send("^{Tab}")
;!z:: Send("^+{Tab}")
!p:: RunAcrobatFlie()
CapsLock:: OpenSelectedFiles()
#HotIf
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
    A_Clipboard := Sort(text, "\")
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
; mode = "run"    ：优先运行可执行文件，再以单实例打开图像和文本
; mode = "editPy" ：兼容旧调用名，实际把 textfile 中所有类型交给 EmEditor 编辑
OpenSelectedFiles(mode := "run") {
    global EmEditorPath, psExe, imageFile, textfile, executableFile

    selectedFiles := GetSelectedFiles()
    if (selectedFiles.Length = 0) {
        ToolTip("没有选中任何文件")
        SetTimer(() => ToolTip(), -1500)
        return
    }

    executables := []
    imageFiles := []
    textFiles := []
    editText := StrLower(mode) = "editpy"

    ; 先完成分类，确保无参数模式按 可执行文件 -> 图像 -> 文本 顺序处理。
    for filePath in selectedFiles {
        if DirExist(filePath) || !FileExist(filePath)
            continue

        SplitPath(filePath, , &dir, &ext)
        normalizedExt := "." . StrLower(ext)

        ; 编辑模式只处理 textfile 列表；因此 .py 也能作为文本打开。
        if editText {
            for pattern in StrSplit(textfile, ";") {
                if ("*" . normalizedExt = StrLower(pattern)) {
                    textFiles.Push(filePath)
                    break
                }
            }
            continue
        }

        ; 无参数模式优先识别可执行文件；.py 不会同时进入文本分支。
        isExecutable := false
        for pattern in StrSplit(executableFile, ";") {
            if ("*" . normalizedExt = StrLower(pattern)) {
                isExecutable := true
                break
            }
        }
        if isExecutable {
            executables.Push({ path: filePath, dir: dir, ext: normalizedExt })
            continue
        }

        isImage := false
        for pattern in StrSplit(imageFile, ";") {
            if ("*" . normalizedExt = StrLower(pattern)) {
                isImage := true
                break
            }
        }
        if isImage {
            imageFiles.Push(filePath)
            continue
        }

        isText := false
        for pattern in StrSplit(textfile, ";") {
            if ("*" . normalizedExt = StrLower(pattern)) {
                isText := true
                break
            }
        }
        if isText
            textFiles.Push(filePath)

        ; 未分类扩展名直接忽略。
    }

    if editText {
        if (textFiles.Length = 0) {
            ToolTip("没有选中文本文件")
            SetTimer(() => ToolTip(), -1500)
            return
        }

        emParams := ""
        for filePath in textFiles
            emParams .= '"' . filePath . '" '

        ; EmEditor 官方命令行说明：
        ; https://help.emeditor.com/en/howto/file/file_commandline
        ; 直接传完整路径即可复用已运行实例；不要添加 /act 或 /sp。
        Run_AsUser(EmEditorPath, Trim(emParams))
        return
    }

    ; 可执行文件优先使用 pwsh；-NoExit 保证程序结束后终端窗口保持打开。
    pwshPath := FindPwshExe()
    for execObj in executables {
        launchedWithPwsh := false
        if (pwshPath != "") {
            psDir := StrReplace(execObj.dir, "'", "''")
            psPath := StrReplace(execObj.path, "'", "''")

            if (execObj.ext = ".py")
                psCommand := "Set-Location -LiteralPath '" . psDir . "'; & python -- '" . psPath . "'"
            else
                psCommand := "Set-Location -LiteralPath '" . psDir . "'; & '" . psPath . "'"

            psParams := '-NoExit -Command "' . psCommand . '"'
            try {
                Run_AsUser(pwshPath, psParams, A_WinDir)
                launchedWithPwsh := true
            }
        }

        ; 找不到或无法启动 pwsh 时回退到 cmd。
        if !launchedWithPwsh {
            if (execObj.ext = ".py")
                cmdCommand := 'python "' . execObj.path . '"'
            else if (execObj.ext = ".bat")
                cmdCommand := 'call "' . execObj.path . '"'
            else
                cmdCommand := '"' . execObj.path . '"'

            cmdParams := "/k " . cmdCommand
            cmdWorkingDir := execObj.dir

            ; cmd.exe 不能直接以 UNC 路径作为当前目录；pushd 可临时映射并进入共享目录。
            if (SubStr(execObj.dir, 1, 2) = "\\") {
                cmdParams := '/k pushd "' . execObj.dir . '" && ' . cmdCommand
                cmdWorkingDir := A_WinDir
            }

            Run_AsUser(A_ComSpec, cmdParams, cmdWorkingDir)
        }
    }

    ; Photoshop：排序后把所有图像作为一组参数传给同一个 Photoshop 实例。
    if (imageFiles.Length > 0) {
        imageList := ""
        for filePath in imageFiles {
            if (imageList != "")
                imageList .= "`n"
            imageList .= filePath
        }
        imageList := Sort(imageList)

        if FileExist(psExe) {
            imageParams := ""
            for filePath in StrSplit(imageList, "`n")
                imageParams .= '"' . filePath . '" '

            Run_AsUser(psExe, Trim(imageParams))
            Sleep(500)
            if WinWait("ahk_class Photoshop", , 2)
                WinActivate
        } else {
            MsgBox("找不到 Photoshop 程序。", "错误", 16)
        }
    }

    ; EmEditor：同批文本一次传入，完整路径会由 EmEditor 默认复用现有实例。
    if (textFiles.Length > 0) {
        emParams := ""
        for filePath in textFiles
            emParams .= '"' . filePath . '" '

        Run_AsUser(EmEditorPath, Trim(emParams))
    }
}


FindPwshExe() {
    ; 优先从 PATH 中查找 pwsh.exe。
    for pathDir in StrSplit(EnvGet("PATH"), ";") {
        pathDir := Trim(pathDir, ' "')
        if (pathDir = "")
            continue

        candidate := RTrim(pathDir, "\/") . "\pwsh.exe"
        if FileExist(candidate)
            return candidate
    }

    ; PATH 未包含时，检查常见安装位置。
    candidates := [
        A_ProgramFiles "\PowerShell\7\pwsh.exe",
        A_ProgramFiles "\PowerShell\7-preview\pwsh.exe",
        EnvGet("LOCALAPPDATA") "\Microsoft\WindowsApps\pwsh.exe"
    ]
    for candidate in candidates {
        if FileExist(candidate)
            return candidate
    }

    return ""
}

RunAcrobatFlie() {
    ; 1. 获取资源管理器中选中的文件
    files := GetSelectedFiles()
    if (files.Length = 0) {
        MsgBox("未选中任何文件。")
        return
    }
    ; 2. 从注册表读取 Acrobat.exe 路径
    ; 优先读取默认值（App Paths 的标准做法）
    acrobatPath := ""
    try {
        acrobatPath := RegRead(
            "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Acrobat.exe",
            ""
        )
    } catch {
        ; 默认值不存在时，尝试读取 "Path" 值（部分安装方式会写入此处）
        try {
            acrobatPath := RegRead(
                "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Acrobat.exe",
                "Path"
            )
        }
    }
    if (acrobatPath = "" || !FileExist(acrobatPath)) {
        MsgBox("未能从注册表找到 Acrobat.exe，请确认已正确安装。")
        return
    }
    ; 3. 构建命令行，每个文件路径都用引号包裹，避免空格导致解析错误
    cmd := '"' . acrobatPath . '"'
    for file in files {
        cmd .= ' "' . file . '"'
    }
    ; 4. 执行。不添加 /n 参数，Acrobat 默认会在单个实例中打开多个文件。
    ; 如果希望强制新实例，可以在路径后加上 " /n"。
    try {
        Run(cmd, , , &pid)
        ; 注意：若 Acrobat 将文件传递给已有实例，pid 可能是启动器进程且会立即退出，
        ; 因此不建议完全依赖此 PID 来锁定窗口。此处仅作记录，便于调试。
    } catch as e {
        MsgBox("启动 Acrobat 失败：" . e.Message)
    }
}
Pathswitching() {
    ; 获取当前资源管理器窗口及路径
    hwnd := WinExist("A")
    currentPath := GetExplorerPath(hwnd)

    if (currentPath = "") {
        ShowTip("无法获取当前资源管理器路径")
        return
    }

    ; 获取剪贴板内容
    folderName := Trim(A_Clipboard, " `t`r`n")

    ; 剪贴板为空时不执行操作
    if (folderName = "")
        return

    ; 确保剪贴板内容是单级文件夹名称
    if (InStr(folderName, "\")
        || InStr(folderName, "/")
        || folderName = "."
        || folderName = "..") {
        ShowTip("剪贴板内容不是有效的文件夹名称")
        return
    }

    ; 不处理磁盘根目录或 UNC 共享根目录
    if (RegExMatch(currentPath, "i)^[A-Z]:\\?$")
        || RegExMatch(currentPath, "^\\\\[^\\]+\\[^\\]+\\?$")) {
        ShowTip("当前路径没有可替换的末级目录")
        return
    }

    ; 提取当前路径的父目录
    SplitPath currentPath, &lastFolder, &parentPath

    if (parentPath = "" || lastFolder = "") {
        ShowTip("无法解析当前资源管理器路径")
        return
    }

    ; 拼接目标路径
    targetPath := RTrim(parentPath, "\") "\" folderName

    ; UNC 路径首先测试服务器是否可访问
    if !IsUncServerPingable(targetPath, 2000) {
        RegExMatch(targetPath, "^\\\\([^\\]+)", &match)
        ShowTip("网络服务器无法访问或未响应 Ping：`n" match[1])
        return
    }

    ; 判断目标文件夹是否存在
    if !DirExist(targetPath) {
        ShowTip("目标文件夹不存在：`n" targetPath)
        return
    }

    ; 在当前资源管理器窗口中跳转
    if !NavigateExplorer(hwnd, targetPath) {
        ShowTip("无法在当前资源管理器窗口中执行跳转")
    }
}
; 测试 UNC 网络服务器是否能够响应 Ping
; 非 UNC 路径直接返回 true
IsUncServerPingable(path, timeoutMs := 2000) {
    ; 提取 UNC 服务器名称
    if !RegExMatch(path, "^\\\\([^\\]+)\\", &match)
        return true

    server := match[1]

    try {
        ; 发送 1 个 Ping 数据包，等待时间 2000 毫秒
        exitCode := RunWait(
            'ping.exe -n 1 -w ' timeoutMs ' "' server '"',
            ,
            "Hide"
        )

        return exitCode = 0
    } catch {
        return false
    }
}


; 在指定的资源管理器窗口中跳转
NavigateExplorer(targetHwnd, targetPath) {
    for window in ComObject("Shell.Application").Windows {
        try {
            if (window.HWND = targetHwnd) {
                window.Navigate(targetPath)
                return true
            }
        } catch {
            continue
        }
    }

    return false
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
SmartPaste() {
    global SIZE_THRESHOLD
    global FILE_COUNT_THRESHOLD
    explorerHwnd := WinGetID("A")
    if !explorerHwnd {
        ShowTip("无法获取当前 Explorer 窗口。")
        return
    }
    ; 第一次快照：窗口唯一 ID + 当前打开路径
    targetDir := GetExplorerPath(explorerHwnd)
    if (targetDir = "") {
        ShowTip("无法获取当前 Explorer 目标路径。")
        return
    }
    ; 源存在与否交 robocopy 判断，此处仅解析文本行
    fileList := GetClipboardPaths()
    if (fileList.Length = 0) {
        ShowTip("剪贴板中没有有效的源路径。")
        return
    }
    ; 仅用第一行文件路径与目标位置对比
    firstLocation := GetSourceLocation(fileList[1])
    if SameWindowsPath(firstLocation, targetDir) {
        PasteAfterVerify(explorerHwnd, targetDir)
        return
    }
    targetVolume := GetVolumeKey(targetDir)
    sourceVolume := GetVolumeKey(firstLocation)
    if (targetVolume = "" || sourceVolume = "") {
        ShowTip("无法判断源 / 目标所在的磁盘或 UNC 共享。")
        return
    }
    ; 同盘（含同一 UNC 共享）始终走系统默认
    if (sourceVolume = targetVolume) {
        PasteAfterVerify(explorerHwnd, targetDir)
        return
    }
    ; 跨盘：递归统计大小和数量
    ShowTip("正在统计跨盘文件数量和大小...", 2000)
    stats := CollectFileStats(fileList)
    useRobocopy := (
        stats.totalSize > SIZE_THRESHOLD
        || stats.fileCount > FILE_COUNT_THRESHOLD
    )
    if !useRobocopy {
        PasteAfterVerify(explorerHwnd, targetDir)
        return
    }
    ; 实际粘贴前二次核对：同一窗口 ID 的当前路径必须与快照一致
    if !VerifyExplorerTarget(explorerHwnd, targetDir)
        return
    hasUNCPath := IsUNCPath(targetDir) || IsUNCPath(fileList[1])
    isMove := (GetDropEffect() = "move")
    batchInfo := BuildRobocopyBatch(
        fileList,
        targetDir,
        isMove,
        hasUNCPath,
        stats.totalSize
    )
    if !batchInfo.ok {
        ShowTip(batchInfo.reason)
        return
    }
    statusMsg := (isMove ? "移动" : "复制")
        . " (总计: "
        . Round(stats.totalSize / 1024 / 1024 / 1024, 2)
        . " GB)"
    ShowTip("Robocopy 正在" statusMsg "...", 3000)
    try {
        Run_AsUser(batchInfo.batFile)
    } catch {
        ShowTip("无法启动 Robocopy 批处理文件。")
        return
    }
}
; 实际粘贴前二次核对，通过后再走系统默认粘贴
PasteAfterVerify(explorerHwnd, targetDir) {
    if !VerifyExplorerTarget(explorerHwnd, targetDir)
        return false
    return SafeSystemPaste(explorerHwnd)
}
; 根据窗口唯一 ID 重取路径并与快照对比
VerifyExplorerTarget(hwnd, expectedPath) {
    if !WinExist("ahk_id " hwnd) {
        ShowTip("原 Explorer 窗口已失效，已取消本次粘贴。")
        return false
    }
    currentPath := GetExplorerPath(hwnd)
    if (currentPath = "") {
        ShowTip("无法再次获取原 Explorer 路径，已取消本次粘贴。")
        return false
    }
    if !SameWindowsPath(currentPath, expectedPath) {
        ShowTip(
            "原 Explorer 窗口路径已变化，已取消本次粘贴。`n`n"
            . "原目标：`n"
            . expectedPath
            . "`n`n当前目标：`n"
            . currentPath
        )
        return false
    }
    return true
}
SafeSystemPaste(explorerHwnd) {
    try {
        ControlSend("^v",, "ahk_id " explorerHwnd)
        return true
    } catch {
        ShowTip(
            "无法向原 Explorer 窗口发送 Ctrl+V，"
            . "已取消本次粘贴。"
        )
        return false
    }
}
GetClipboardPaths() {
    paths := []
    rawClip := A_Clipboard
    if (rawClip = "")
        return paths
    Loop Parse, rawClip, "`n", "`r" {
        path := Trim(A_LoopField)
        if (path = "")
            continue
        ; 去掉资源管理器复制路径时可能出现的首尾引号
        if (
            StrLen(path) >= 2
            && SubStr(path, 1, 1) = Chr(34)
            && SubStr(path, -1) = Chr(34)
        ) {
            path := SubStr(
                path,
                2,
                StrLen(path) - 2
            )
        }
        if (path = "")
            continue
        ; 源存在与否交 robocopy 判断，此处直接收录
        paths.Push(path)
    }
    return paths
}
GetSourceLocation(path) {
    attr := FileExist(path)
    if InStr(attr, "D")
        return RTrim(path, "\/")
    SplitPath(
        path,
        &fileName,
        &parentDir
    )
    return RTrim(parentDir, "\/")
}
SameWindowsPath(path1, path2) {
    p1 := StrLower(RTrim(path1, "\/"))
    p2 := StrLower(RTrim(path2, "\/"))
    return (p1 = p2)
}
GetVolumeKey(path) {
    ; UNC：取 \\server\share 作为同一共享判断依据（支持任意深度的子目录）
    if RegExMatch(
        path,
        "^\\\\([^\\]+)\\([^\\]+)",
        &m
    ) {
        return (
            "\\"
            . StrLower(m[1])
            . "\"
            . StrLower(m[2])
        )
    }
    ; 本地磁盘：
    ; C:\...
    if RegExMatch(
        path,
        "^[A-Za-z]:"
    ) {
        return StrUpper(SubStr(path, 1, 2))
    }
    return ""
}
IsUNCPath(path) {
    return RegExMatch(
        path,
        "^\\\\[^\\]+\\[^\\]+"
    )
}
; 跨盘统计：只累加大小和数量，不检查 Explorer、不校验源存在（交 robocopy 判断）
CollectFileStats(paths) {
    totalSize := 0
    fileCount := 0
    for sourcePath in paths {
        attr := FileExist(sourcePath)
        ; ====================================================
        ; 文件夹
        ; ====================================================
        if InStr(attr, "D") {
            scanPath := RTrim(
                sourcePath,
                "\/"
            ) . "\*"
            try {
                Loop Files, scanPath, "FR" {
                    fileCount += 1
                    totalSize += A_LoopFileSize
                }
            } catch {
                ; 统计失败交 robocopy 判断，继续下一个源
            }
        ; ====================================================
        ; 单个文件（含已不存在的源：计数保留，大小能读则累加）
        ; ====================================================
        } else {
            fileCount += 1
            try {
                totalSize += FileGetSize(sourcePath)
            } catch {
            }
        }
    }
    return {
        ok: true,
        totalSize: totalSize,
        fileCount: fileCount
    }
}
BuildRobocopyBatch(
    paths,
    targetDir,
    isMove,
    hasUNCPath,
    totalSize
) {
    global ROBOCOPY_EXE
    global ROBOCOPY_OPTIONS
    ; 唯一名称，避免连续快速按 Ctrl+V 时碰撞
    suffix :=
        A_TickCount
        . "_"
        . Random(1000, 9999)
    batFile :=
        A_Temp
        . "\robocopy_"
        . suffix
        . ".bat"
    notifyFile :=
        A_Temp
        . "\robocopy_notify_"
        . suffix
        . ".ahk"
    statusText :=
        (isMove ? "移动" : "复制")
        . " (总计: "
        . Round(totalSize / 1024 / 1024 / 1024, 2)
        . " GB)"
    notifyText :=
        "Autohotkey "
        . statusText
    ; --------------------------------------------------------
    ; 创建一次性通知 AHK
    ; --------------------------------------------------------
    if !CreateNotificationAhk(
        notifyFile,
        notifyText
    ) {
        return {
            ok: false,
            reason:
                "无法创建临时通知 AHK 文件。"
        }
    }
    batContent :=
        "@echo off`r`n"
        . "@setlocal DisableDelayedExpansion`r`n"
        . "chcp 936 >nul`r`n"
    for sourcePath in paths {
        ; 源存在与否交 robocopy 判断：不存在按文件处理，robocopy 会报错
        attr := FileExist(sourcePath)
        isDirectory := InStr(attr, "D")
        options := BuildRobocopyOptions(
            hasUNCPath,
            isMove,
            isDirectory
        )
        if isDirectory {
            sourceDir :=
                RTrim(
                    sourcePath,
                    "\/"
                )
            SplitPath(
                sourceDir,
                &folderName
            )
            destinationDir :=
                JoinPath(
                    targetDir,
                    folderName
                )
            command :=
                BatQuote(ROBOCOPY_EXE)
                . " "
                . BatQuote(sourceDir)
                . " "
                . BatQuote(destinationDir)
                . " "
                . options
        ; ====================================================
        ; 文件
        ; ====================================================
        } else {
            SplitPath(
                sourcePath,
                &fileName,
                &sourceDir
            )
            destinationDir :=
                RTrim(
                    targetDir,
                    "\/"
                )
            command :=
                BatQuote(ROBOCOPY_EXE)
                . " "
                . BatQuote(sourceDir)
                . " "
                . BatQuote(destinationDir)
                . " "
                . BatQuote(fileName)
                . " "
                . options
        }
        batContent .= command "`r`n"
    }
    batContent :=
        batContent
        . BatQuote(A_AhkPath)
        . " "
        . BatQuote(notifyFile)
        . "`r`n"
        . "pause`r`n"
    try {
        file := FileOpen(
            batFile,
            "w",
            "CP936"
        )
        if !file {
            return {
                ok: false,
                reason:
                    "无法创建临时 BAT 文件。"
            }
        }
        file.Write(batContent)
        file.Close()
    } catch Error as err {
        return {
            ok: false,
            reason:
                "写入临时 BAT 文件失败。`n`n"
                . err.Message
        }
    }
    return {
        ok: true,
        batFile: batFile,
        notifyFile: notifyFile
    }
}
BuildRobocopyOptions(
    hasUNCPath,
    isMove,
    isDirectory
) {
    global ROBOCOPY_OPTIONS
    options := ROBOCOPY_OPTIONS
    if hasUNCPath {
        options := RegExReplace(
            options,
            "i)\s*/MT(?::\d+)?",
            ""
        )
        options :=
            Trim(options)
            . " /IPG:5"
    }
    ; --------------------------------------------------------
    ; 文件夹需要递归
    ; --------------------------------------------------------
    if isDirectory
        options .= " /E"
    ; --------------------------------------------------------
    ; 移动
    ; --------------------------------------------------------
    if isMove {
        if isDirectory
            options .= " /MOVE"
        else
            options .= " /MOV"
    }
    return Trim(options)
}
CreateNotificationAhk(
    notifyFile,
    message
) {
    escapedMessage :=
        EscapeAhkString(message)
    content :=
        "#Requires AutoHotkey v2.0`r`n"
        . "#SingleInstance Force`r`n"
        . "MsgBox "
        . Chr(34)
        . escapedMessage
        . Chr(34)
        . "`r`n"
    try {
        file := FileOpen(
            notifyFile,
            "w",
            "UTF-8"
        )
        if !file
            return false
        file.Write(content)
        file.Close()
        return true
    } catch {
        return false
    }
}
EscapeAhkString(value) {
    ; 转义反引号 `
    value := StrReplace(
        value,
        Chr(96),
        Chr(96) . Chr(96)
    )
    ; 转义双引号 "
    value := StrReplace(
        value,
        Chr(34),
        Chr(96) . Chr(34)
    )
    ; 转义回车
    value := StrReplace(
        value,
        Chr(13),
        Chr(96) . "r"
    )
    ; 转义换行
    value := StrReplace(
        value,
        Chr(10),
        Chr(96) . "n"
    )
    return value
}
BatQuote(value) {
    value := StrReplace(
        value,
        "%",
        "%%"
    )
    value := StrReplace(
        value,
        "^",
        "^^"
    )
    value := StrReplace(
        value,
        "&",
        "^&"
    )
    value := StrReplace(
        value,
        "|",
        "^|"
    )
    value := StrReplace(
        value,
        "<",
        "^<"
    )
    value := StrReplace(
        value,
        ">",
        "^>"
    )
    value := StrReplace(
        value,
        "(",
        "^("
    )
    value := StrReplace(
        value,
        ")",
        "^)"
    )
    return Chr(34) . value . Chr(34)
}
JoinPath(baseDir, childName) {
    return (
        RTrim(baseDir, "\/")
        . "\"
        . childName
    )
}
IsFocusedControl(targetClassNN) {
    try {
        focusedChild :=
            ControlGetFocus("A")
        if !focusedChild
            return false
        return (
            ControlGetClassNN(focusedChild)
            = targetClassNN
        )
    } catch {
        return false
    }
}
GetDropEffect() {
    uFormat :=
        DllCall(
            "RegisterClipboardFormat",
            "Str",
            "Preferred DropEffect"
        )
    if !DllCall(
        "IsClipboardFormatAvailable",
        "UInt",
        uFormat
    ) {
        return "copy"
    }
    if !DllCall(
        "OpenClipboard",
        "Ptr",
        0
    ) {
        return "copy"
    }
    hData :=
        DllCall(
            "GetClipboardData",
            "UInt",
            uFormat,
            "Ptr"
        )
    if !hData {
        DllCall(
            "CloseClipboard"
        )
        return "copy"
    }
    pData :=
        DllCall(
            "GlobalLock",
            "Ptr",
            hData,
            "Ptr"
        )
    if !pData {
        DllCall(
            "CloseClipboard"
        )
        return "copy"
    }
    effect :=
        NumGet(
            pData,
            0,
            "UChar"
        )
    DllCall(
        "GlobalUnlock",
        "Ptr",
        hData
    )
    DllCall(
        "CloseClipboard"
    )
    return (
        effect = 2
        ? "move"
        : "copy"
    )
}
ShowTip(text, milliseconds := 2000) {
    ToolTip(text)
    SetTimer(ClearToolTip, -milliseconds)
}
ClearToolTip(*) {
    ToolTip()
}
ModifySelectedFilesLastWriteTime() {
    files := GetSelectedFiles()
    if (files.Length = 0) {
        MsgBox("未选中任何文件。", "修改日期", "Icon!")
        return
    }

    ib := InputBox(
        "输入日期、时间或两者：" "`n`n"
        . "日期：20261010 或 2026-10-10" "`n"
        . "时间：12:00 或 12:00:00" "`n"
        . "日期 + 时间：20261010 12:00:00" "`n`n"
        . "留空：使用当前系统日期和时间",
        "修改文件修改日期",
        "w420 h230"
    )

    if (ib.Result = "Cancel")
        return

    try {
        spec := ParseLastWriteInput(Trim(ib.Value))
    } catch as e {
        MsgBox(e.Message, "输入格式错误", "Icon!")
        return
    }

    success := 0
    failed := []

    for path in files {
        try {
            SetLastWriteTime(path, spec)
            success += 1
        } catch as e {
            failed.Push(path "`n  " e.Message)
        }
    }

    result := "处理完成。`n"
        . "成功：" success " 个`n"
        . "失败：" failed.Length " 个"

    if (failed.Length) {
        result .= "`n`n失败详情：`n"
        for item in failed
            result .= item "`n"
    }

    MsgBox(result, "修改日期结果", failed.Length ? "Icon!" : "Iconi")
}

ParseLastWriteInput(s) {
    ; 返回日期、时间字段，以及需要覆盖的字段标志。
    if (s = "") {
        now := A_Now
        return {
            date: true,
            time: true,
            y: SubStr(now, 1, 4) + 0,
            mo: SubStr(now, 5, 2) + 0,
            d: SubStr(now, 7, 2) + 0,
            h: SubStr(now, 9, 2) + 0,
            mi: SubStr(now, 11, 2) + 0,
            sec: SubStr(now, 13, 2) + 0,
            ms: A_MSec + 0
        }
    }

    datePart := ""
    timePart := ""

    ; 日期 + 时间，允许空格或 T 分隔。
    if RegExMatch(s, "i)^(.+?)[ T]+(\d{1,2}:\d{2}(?::\d{2})?)$", &m) {
        datePart := Trim(m[1])
        timePart := m[2]
    } else if RegExMatch(s, "^\d{4}[-/]?\d{2}[-/]?\d{2}$") {
        datePart := s
    } else if RegExMatch(s, "^\d{1,2}:\d{2}(?::\d{2})?$") {
        timePart := s
    } else {
        throw Error("无法识别输入格式：" s)
    }

    spec := {
        date: datePart != "",
        time: timePart != "",
        y: 0, mo: 0, d: 0,
        h: 0, mi: 0, sec: 0, ms: 0
    }

    if (datePart != "") {
        if !RegExMatch(
            datePart,
            "^(\d{4})[-/]?(\d{2})[-/]?(\d{2})$",
            &dm
        )
            throw Error("日期格式错误，应为 YYYYMMDD 或 YYYY-MM-DD。")

        spec.y := dm[1] + 0
        spec.mo := dm[2] + 0
        spec.d := dm[3] + 0
    }

    if (timePart != "") {
        if !RegExMatch(
            timePart,
            "^(\d{1,2}):(\d{2})(?::(\d{2}))?$",
            &tm
        )
            throw Error("时间格式错误，应为 HH:mm 或 HH:mm:ss。")

        spec.h := tm[1] + 0
        spec.mi := tm[2] + 0
        spec.sec := tm[3] = "" ? 0 : tm[3] + 0
    }

    return spec
}


SetLastWriteTime(path, spec) {
    ; FILE_WRITE_ATTRIBUTES = 0x100
    ; FILE_FLAG_BACKUP_SEMANTICS 支持打开目录。
    hFile := DllCall(
        "Kernel32\CreateFileW",
        "Str", path,
        "UInt", 0x100,
        "UInt", 0x7,
        "Ptr", 0,
        "UInt", 3,              ; OPEN_EXISTING
        "UInt", 0x02000000,     ; FILE_FLAG_BACKUP_SEMANTICS
        "Ptr", 0,
        "Ptr"
    )

    if (hFile = -1 || hFile = 0)
        throw Error("无法打开文件，Windows 错误码：" A_LastError)

    try {
        ; 仅在只改日期或只改时间时读取原修改时间，
        ; 转换为本地时间后保留未指定的部分。
        if !(spec.date && spec.time) {
            oldFT := Buffer(8, 0)

            if !DllCall(
                "Kernel32\GetFileTime",
                "Ptr", hFile,
                "Ptr", 0,
                "Ptr", 0,
                "Ptr", oldFT.Ptr,
                "Int"
            )
                throw Error("读取原修改时间失败，错误码：" A_LastError)

            utcST := Buffer(16, 0)
            localST := Buffer(16, 0)

            if !DllCall(
                "Kernel32\FileTimeToSystemTime",
                "Ptr", oldFT.Ptr,
                "Ptr", utcST.Ptr,
                "Int"
            )
                throw Error("转换原修改时间失败，错误码：" A_LastError)

            if !DllCall(
                "Kernel32\SystemTimeToTzSpecificLocalTime",
                "Ptr", 0,
                "Ptr", utcST.Ptr,
                "Ptr", localST.Ptr,
                "Int"
            )
                throw Error("转换本地时间失败，错误码：" A_LastError)
        } else {
            localST := Buffer(16, 0)
        }

        ; 只覆盖用户输入的日期和/或时间字段。
        if spec.date {
            NumPut("UShort", spec.y,  localST, 0)
            NumPut("UShort", spec.mo, localST, 2)
            NumPut("UShort", spec.d,  localST, 6)
        }

        if spec.time {
            NumPut("UShort", spec.h,   localST, 8)
            NumPut("UShort", spec.mi,  localST, 10)
            NumPut("UShort", spec.sec, localST, 12)
            NumPut("UShort", spec.ms,  localST, 14)
        }

        ; 本地 SYSTEMTIME -> UTC SYSTEMTIME。
        utcST := Buffer(16, 0)

        if !DllCall(
            "Kernel32\TzSpecificLocalTimeToSystemTime",
            "Ptr", 0,
            "Ptr", localST.Ptr,
            "Ptr", utcST.Ptr,
            "Int"
        )
            throw Error("本地时间转换 UTC 失败，错误码：" A_LastError)

        ; UTC SYSTEMTIME -> UTC FILETIME。
        newFT := Buffer(8, 0)

        if !DllCall(
            "Kernel32\SystemTimeToFileTime",
            "Ptr", utcST.Ptr,
            "Ptr", newFT.Ptr,
            "Int"
        )
            throw Error("日期或时间无效，错误码：" A_LastError)

        ; 只传入 LastWriteTime。
        ; 创建时间和访问时间传 NULL，不做修改。
        if !DllCall(
            "Kernel32\SetFileTime",
            "Ptr", hFile,
            "Ptr", 0,
            "Ptr", 0,
            "Ptr", newFT.Ptr,
            "Int"
        )
            throw Error("写入修改时间失败，错误码：" A_LastError)
    } finally {
        DllCall("Kernel32\CloseHandle", "Ptr", hFile)
    }
}