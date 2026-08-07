; ==========================================
; Main.ahk - 脚本主入口
; ==========================================
#Requires AutoHotkey v2.0
; --- 1. 初始化 (必须最先引入) ---
#Include 'includes\1_GlobalsVariables_Settings.ahk'
#Include 'includes\1_WindowGroups.ahk'
#Include 'includes\2_Timers_Globla.ahk'
#Include 'includes\2_Timers_ModIfyword.ahk'
#Include 'includes\2_Timers_Imageclass.ahk'
#Include 'includes\2_Timers_UCADinput.ahk'
#Include 'includes\2_Timers_Datum_Android.ahk'
#Include 'includes\3_Functions.ahk'
#Include 'includes\lib\GestureCore.ahk'
#Include 'includes\lib\GestureRecognizer.ahk'
#Include 'includes\lib\GestureAction.ahk'
#Include 'includes\1_GestureRegister.ahk'
; ==========================================
; 自动执行段结束。以下引入热键  
; ==========================================
; --- 3. 应用程序特定热键 ---
#Include 'includes\Acrobat.ahk'
#Include 'includes\Box06_f.ahk'
#Include 'includes\Chrome.ahk'
#Include 'includes\EmEditor.ahk'
#Include 'includes\Everything.ahk'
#Include 'includes\Explorer.ahk'
#Include 'includes\Imageclass.ahk'
#Include 'includes\Modifyword.ahk'
#Include 'includes\Photoshop_hotkeys.ahk'
#Include 'includes\PhotoViewer_hotkeys.ahk'
#Include 'includes\Procii.ahk'
#Include 'includes\UCADinput_all_hotkeys.ahk'
#Include 'includes\UCADinput_functions.ahk'
#Include 'includes\WPS_Spreadsheet.ahk'
; --- 4. 全局热键 ---
#Include 'includes\other.ahk'
#Include 'includes\global_hotkeys.ahk'
; 确保主文件末尾清除所有的条件限制
#HotIf