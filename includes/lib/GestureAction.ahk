;============================================================
; GestureAction.ahk - 手势动作注册表
;
; 职责：保存 token -> 动作列表，分发动作
; 匹配规则：作用域精确匹配优先于全局（scope 为空）；
;           无精确匹配时回退全局；同优先级下后注册者覆盖先注册者。
;============================================================

class GestureAction {
    ; token -> Array，每项为 { scope, action }
    static registered := Map()

    ; 注册动作；action 可为函数对象（推荐）、函数名字符串，或动作数组（依次执行）
    static Register(token, action, scope := "") {
        if Type(action) == "Array"
            action := GestureAction.Sequence(action, token)
        else if Type(action) == "String"
            action := %action%
        if not HasMethod(action, "Call")
            throw ValueError("手势动作必须是函数对象: " token)

        if not GestureAction.registered.Has(token)
            GestureAction.registered[token] := []
        GestureAction.registered[token].Push({scope: scope, action: action})
    }

    ; 动作数组 -> 单个动作：按注册顺序依次执行每一项
    static Sequence(actions, token) {
        fnList := []
        for item in actions {
            if Type(item) == "String"
                item := %item%
            if not HasMethod(item, "Call")
                throw ValueError("手势动作必须是函数对象: " token)
            fnList.Push(item)
        }
        return (*) => GestureAction.RunActions(fnList)
    }

    ; 依次执行一组动作（Sequence 生成的绑定动作的底层实现）
    static RunActions(actions) {
        for fn in actions
            fn.Call()
    }

    ; 分发动作；返回是否命中
    ; 窗口限定手势优先于全局同名手势：先找精确作用域匹配，
    ; 找不到才回退全局（scope 为空）条目。
    static Dispatch(token, scope) {
        entries := GestureAction.registered.Get(token, [])
        exact := ""
        fallback := ""
        for entry in entries {
            if entry.scope == scope
                exact := entry
            else if entry.scope == ""
                fallback := entry
        }
        matched := exact != "" ? exact : fallback
        if matched == ""
            return false

        matched.action.Call()
        return true
    }
}
