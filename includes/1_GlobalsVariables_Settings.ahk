ListLines 0
ProcessSetPriority "High"
A_MenuMaskKey := "vkE8"
SetWinDelay 20
DetectHiddenWindows 0
DetectHiddenText 0
FileEncoding("CP936")
Send "{Alt Up}{Ctrl Up}{Shift Up}{LWin Up}{RWin Up}{a Up}"
; ============================================================
; 俄文/英文OCR校对辅助面板 v1.2
; Alt+A 切换面板（仅在图文校对Chrome窗口内生效）
; ============================================================

BROWSER_TITLE  := "图文校对程序 - Google Chrome"
SLEEP_ACTIVATE := 50      ; 激活浏览器后等待(ms)
SLEEP_EDIT     := 320         ; 打开文本输入框后等待(ms)

undefined_A := 0
undefined_B := 0
unacceptable := 0
if ClashTun("141") {
unacceptable := 1
undefined_A := 1
SLEEP_EDIT := 50
} else if ClashTun("80") {
unacceptable := 1
undefined_B := 1
SLEEP_EDIT := 100
full_command_line := DllCall("GetCommandLine", "str")
if not (A_IsAdmin or RegExMatch(full_command_line, " /restart(?!\S)")) {
    try
    {
        if A_IsCompiled
            Run '*RunAs "' A_ScriptFullPath '" /restart'
        else
            Run '*RunAs "' A_AhkPath '" /restart "' A_ScriptFullPath '"'
    }
    ExitApp
}
} else {
Persistent 0
exit
}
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
ScriptPaused := true
UCAD_title := ""
UCADtitleTemp := ""
EmEditorPath := "D:\program\EmEditor\EmEditor.exe"
ghostwriterPath := "D:\program\ghostwriter\ghostwriter.exe"
EverythingPath := "C:\Program Files\Everything 1.5a\Everything.exe"
psExe := "C:\Program Files\Adobe\Photoshop CC\Photoshop.exe"
; psExe := "C:\Program Files\Adobe\Adobe Photoshop 2020\Photoshop.exe"
QRResearchFilePath := "D:\program\QR_Research\log.txt"
FSCrossHairRun := '"D:\program\FSCapture\FSCrossHair.exe" "913549" "2" "1" "255" "2" "1" "1" "0" "10" "66738" "关闭" "暂停 / 继续" "已暂停" "水平线" "垂直线" "双线" "阅读模式"'

Russian_alphabet := [
    ["а","б","в","г","д","е","ё","ж","з","и","й"],
    ["к","л","м","н","о","п","р","с","т","у","ф"],
    ["х","ц","ч","ш","щ","ъ","ы","ь","э","ю","я"],
    ["є","і","ї","ѣ","ѵ","љ"]
]

English_alphabet := [
    ["q","w","e","r","t","y","u","i","o","p"],
    ["a","s","d","f","g","h","j","k","l"],
    ["z","x","c","v","b","n","m"]
]

punctuation_marks := [
    ["□","…","-","",",",".","„","“","”","«","»"],
    ["!","?","—","·","№"]
]


; ---------- 布局常量（全部只算一次，后续仅改上面三个数组即可自适应） ----------
BW      := 44   ; 按钮宽度(px)
BH      := 40   ; 按钮高度(px)
GAP     := 3    ; 按钮间距(px)
MGN     := 5    ; 面板边距(px)
SEP     := 6    ; 分隔线上下留白(px)
RADIO_H := 26   ; Radio 行高度(px)

maxCols := 0
for row in Russian_alphabet
    maxCols := Max(maxCols, row.Length)
for row in English_alphabet
    maxCols := Max(maxCols, row.Length)
for row in punctuation_marks
    maxCols := Max(maxCols, row.Length)

maxLetterRows := Max(Russian_alphabet.Length, English_alphabet.Length)
maxPunctRows  := punctuation_marks.Length

lineW := maxCols * BW + (maxCols - 1) * GAP
guiW  := MGN * 2 + maxCols * BW + (maxCols - 1) * GAP

radioY   := MGN
sep1Y    := radioY + RADIO_H + SEP
matrixY  := sep1Y + 2 + SEP
sep2Y    := matrixY + maxLetterRows * (BH + GAP) - GAP + SEP
punctY   := sep2Y + 2 + SEP
guiH := punctY + maxPunctRows * BH + (maxPunctRows - 1) * GAP + MGN
