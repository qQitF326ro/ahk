#HotIf WinActive("ImageClass ahk_exe imageclass.exe", "当前文件已是最后一页，是否进行拷贝！")
XButton2::
Capslock:: {
    PostMessage(0x00F5, 0, 0, "Button1")
    CoordMode("ToolTip", "Screen")
    SetTitleMatchMode "RegEx"
    If WinWaitActive("ImageClass ahk_exe imageclass.exe", "文件拷贝完成", 5) {
        OutputVar := ControlGetText("Static2")
        ToolTip(OutputVar, PosX, PosY)
        SetTimer(() => ToolTip(), -3000)
        Sleep 10
        WinClose "ImageClass ahk_exe imageclass.exe", "文件拷贝完成"
    }
    Sleep 1000
    exit
}
#HotIf WinActive("图像分类程序 ahk_exe imageclass.exe")
^c:: {
    Send("^o")
    textPath := A_Clipboard
    If WinWaitActive("选择目录", , 5) {
        Sleep(50)
        EditPaste(textPath, "Edit1")
        EditPaste(textPath, "Edit2")
        Sleep(50)
        Send("{Enter}")
        Sleep(100)
        Send("{Ctrl Up}")
    }
}
#HotIf WinActive("ahk_exe imageclass.exe")
XButton2:: return
+WheelUp:: {
    control := ControlGetClassNN(ControlGetFocus("A"))
    loop 8
        try SendMessage(0x0115, 0, 0, control, "A")
}
+WheelDown:: {
    control := ControlGetClassNN(ControlGetFocus("A"))
    loop 8
        try SendMessage(0x0115, 1, 0, control, "A")
}
WheelUp:: Send("{PgUp}")
!WheelUp:: Send("{F5}")
WheelDown:: Send("{PgDn}")
f:: {
    OutputVar := WinGetTitle()
    if !InStr(OutputVar, "jpg") {
        ToolTip("标题中没有JPG位置信息。")
        SetTimer(() => ToolTip(), -1500)
        Exit()
    }
    Run_AsUser(psExe, OutputVar)
    If WinWaitActive("ahk_class Photoshop", , 1) {
        WinActivate "ahk_class Photoshop"
        Send("^1")
    }
}
