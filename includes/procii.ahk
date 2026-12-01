#HotIf WinActive("字模二次处理 ahk_exe procii.exe")
~v:: DoubleClick()
~t:: DoubleClick()
~d:: DoubleClick()
~s:: DoubleClick()
!F4:: ForcedWinKill()

DoubleClick() {
    Try WinClose "字模二次处理 ahk_class #32770", "请先点击一下当前错字"
    Click
    Sleep(10)
    Click
    Sleep(40)
    Click
}