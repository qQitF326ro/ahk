ListLines 0
ProcessSetPriority "High"
A_MenuMaskKey := "vkE8"
SetWinDelay 20
DetectHiddenWindows 0
DetectHiddenText 0
FileEncoding("CP936")
Send "{Alt Up}{Ctrl Up}{Shift Up}{LWin Up}{RWin Up}{a Up}"
undefined_A := 0
undefined_B := 0
unacceptable := 0
if ClashRule("192.168.31.141") {
unacceptable := 1
undefined_A := 1
SLEEP_EDIT := 50
} else if ClashRule("192.168.31.80") {
unacceptable := 1
undefined_B := 1
SLEEP_EDIT := 100
} else {
exit
}
;full_command_line := DllCall("GetCommandLine", "str")
;if not (A_IsAdmin or RegExMatch(full_command_line, " /restart(?!\S)")) {
;    try
;    {
;        if A_IsCompiled
;            Run '*RunAs "' A_ScriptFullPath '" /restart'
;        else
;            Run '*RunAs "' A_AhkPath '" /restart "' A_ScriptFullPath '"'
;    }
;    ExitApp
;}
global InputDate := ""
global Counter := 1
global PageOffset := 0  ; 初始偏移量默认为 0
Run_ActRecorder()
isBlockPageDown := false
IsWarningShowing := false ; 必须初始化全局状态变量
Pos2Y := A_ScreenHeight * 0.75
PosX := A_ScreenWidth * 0.5
PosY := A_ScreenHeight * 0.5
Proxy1 := ""
Proxy2 := ""
Proxy3 := ""
Proxy4 := ""
Proxy5 := ""
ProxyArray := []
InputMode := true
LastContextHwnd := 0
g_pidNoWinCount := Map()
ProcessedHwnd := Map()
ProcessedMovePid := Map()
ScriptPaused := true
UCAD_title := ""
UCADtitleTemp := ""
imageFile := "*.bmp;*.gif;*.jpeg;*.jpg;*.png;*.psd;*.tif;*.tiff"
textfile  := "*.txt;*.json;*.ahk;*.yaml;*.csv;*.py;*.md;*.bat;*.log;*.ini"
executableFile := "*.exe;*.bat;*.py"
EmEditorPath := "D:\program\EmEditor\EmEditor.exe"
EverythingPath := "C:\Program Files\Everything\Everything.exe"
psExe := "C:\Program Files\Adobe\Photoshop CC\Photoshop.exe"
psExe := "C:\Program Files\Adobe\Adobe Photoshop 2020\Photoshop.exe"
QRResearchFilePath := "D:\program\QR_Research\log.txt"
QReaderServicePort := 0
QReaderServiceBaseURL := ""
QReaderServiceExe := A_ScriptDir "\opencv_3rdparty-wechat_qrcode\dist\qreader_service\qreader_service.exe"
Try CacheDirValue := RegRead("HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Google\Chrome", "DiskCacheDir")
Try DirDelete(CacheDirValue, 1)
global ROBOCOPY_EXE := "robocopy.exe"
global ROBOCOPY_OPTIONS := "/W:20 /J /MT:4"
; 超过 1 GiB 时触发 Robocopy
global SIZE_THRESHOLD := 1024 * 1024 * 1024
; 文件数量超过 50 时触发 Robocopy
global FILE_COUNT_THRESHOLD := 50