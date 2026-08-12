;============================================================
; 1_GestureRegister.ahk - 自定义手势
;
; 全局 RButton 变体：v2 中全局变体优先级最低，
; 仅当其他 #HotIf 变体不触发时才生效。
; 支持左(L) / 右(R) / 上(U) / 下(D) 四个方向及组合轨迹（如 L、LR、LU、LDR）
;============================================================

Gesture.Register("Explorer", "U", (*) => Send("+{home}"))    ; 向上选
Gesture.Register("Explorer", "D", (*) => Send("+{end}"))   ; 向下选
Gesture.Register("Chrome", "U", (*) => Send("^+T"))
Gesture.Register("Chrome", "D", (*) => Send("^w"))
Gesture.Register("Chrome", "L", (*) => Send("^{PgUp}"))
Gesture.Register("Chrome", "R", (*) => Send("^{PgDn}"))
; 多命令示例：LU 轨迹依次执行两个动作（动作数组写法）
;Gesture.Register("Chrome", "D", [
;    () => WinMinimize("A"),
;    () => WinActivate("ahk_class EmEditorMainFrame3")
;])
Gesture.Register("U", (*) => WinMaximize("A"))      ; 窗口最大化
Gesture.Register("D", (*) => WinMinimize("A"))       ; 窗口最小化
Gesture.Register("UD", (*) => WinRestore("A"))
; ---- Alt-Tab 支持：LR 打开/前移，RL 后移，R 激活选中窗口，L 取消菜单 ----
Gesture.Register("LR", (*) => Send("!{Tab}"))
Gesture.Register("RL", (*) => Send("!+{Tab}"))

;============================================================
; 多命令手势写法（无需额外定义命名函数）：
;   AHK v2 的箭头函数只能写单个表达式，不能写 { ... } 代码块；
;   多命令请用“动作数组”，注册时按顺序依次执行：
;   Gesture.Register("Chrome", "LU", [
;       () => Send("^+T")       ; 先执行
;       () => WinMinimize("A")  ; 再执行
;   ])
;   等价写法：定义命名函数后传入函数名：
;   Gesture.Register("Chrome", "LU", MyAction)
; 注意：Gesture.Register("Chrome", "LU", ..., WinMinimize("A"))
;   这种写法会在脚本加载时立即执行 WinMinimize，必须把动作包成函数对象。
;============================================================
