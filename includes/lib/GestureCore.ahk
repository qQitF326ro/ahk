;============================================================
; GestureCore.ahk - 手势核心
;
; 职责：
;   1. 提供 Gesture.Register 注册 API
;   2. 提供 Gesture.Trigger 触发循环（由各热键变体调用）
;   3. 集中管理触发参数
;
; 调用方：gestures\*.ahk 中的 RButton 热键变体
;============================================================

; 统一使用屏幕坐标，保证多显示器下识别一致
; CoordMode("Mouse", "Screen")

class Gesture {
    ; 右键按住超过该毫秒数才进入手势监听
    static HoldMs := 100
    ; 鼠标位置采样间隔（毫秒）
    static PollMs := 10

    ;--------------------------------------------
    ; 注册手势，支持三种写法：
    ;   Gesture.Register("L", action)                全局手势
    ;   Gesture.Register("browser", "L", action)     窗口限定，作用域在前
    ;   Gesture.Register("L", action, "browser")     窗口限定，作用域在后
    ;   Gesture.Register("browser", "L", [a1, a2])   动作数组，依次执行
    ; action 传函数对象（推荐）、函数名字符串，或动作数组
    ;--------------------------------------------
    static Register(a, b, c := unset) {
        if IsSet(c) {
            if HasMethod(b, "Call") or Type(b) == "Array"
                GestureAction.Register(a, b, c)      ; (token, action, scope)
            else
                GestureAction.Register(b, c, a)      ; (scope, token, action)
        } else {
            GestureAction.Register(a, b)             ; (token, action)
        }
    }

    ;--------------------------------------------
    ; 触发循环：由 RButton 热键变体调用
    ; scope 为空字符串表示全局作用域
    ; 流程：按下记录时刻 → 轮询鼠标位置 → 超过 HoldMs 后开始采样
    ;       → 松开结束 → 空轨迹回退右键点击，否则分发动作
    ;--------------------------------------------
    static Trigger(scope := "") {
        pressTime := A_TickCount
        started := false
        recognizer := GestureRecognizer()

        while GetKeyState("RButton", "P") {
            Sleep(Gesture.PollMs)
            MouseGetPos(&x, &y)

            if A_TickCount - pressTime < Gesture.HoldMs
                continue

            if not started {
                ; 超过 HoldMs 才进入监听，锚点取当前鼠标位置
                recognizer.Reset(x, y)
                started := true
                continue
            }

            recognizer.Feed(x, y)

            ; 光标旁实时显示当前轨迹
            token := recognizer.Result()
            if token != ""
                ToolTip("手势: " token)
        }
        ToolTip()

        token := recognizer.Result()
        if token == "" {
            ; 短按或无移动：保持正常右键行为
            Click "Right"
            return
        }

        if not GestureAction.Dispatch(token, scope) {
            ; 未注册手势：短暂提示后消失
            ToolTip("未注册手势: " token)
            Sleep(800)
            ToolTip()
        }
    }
}
