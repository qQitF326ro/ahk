#HotIf WinActive("河北省非税云缴费平台-票据查验")
a:: {
    global SendCount_hb := 0
    ToolTip("重新开始")
    SetTimer(() => ToolTip(), -2000)
    return
}
d:: {
    global SendCount_hb
    SendCount_hb++
    if (SendCount_hb = 1) {
        Send("{Text}" Proxy1)
    }
    else if (SendCount_hb = 2) {
        Send("{Text}" Proxy2)
    }
    else if (SendCount_hb = 3) {
        Send("{Text}" Proxy3)
    }
    else if (SendCount_hb = 4) {
        Send("{Text}" Proxy5)
        ToolTip("完成一组填充。")
        SetTimer(() => ToolTip(), -2000)
    }
    else {
        SendCount_hb := 0
        return
    }
    return
}