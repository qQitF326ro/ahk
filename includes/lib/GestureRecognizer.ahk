;============================================================
; GestureRecognizer.ahk - 手势识别器
;
; 职责：轨迹采样、方向判定、同向合并
; 算法：锚点位移达到阈值才判定方向；按主导轴归类；
;       与上次方向相同则合并，不同则追加；锚点随判定更新。
;============================================================

class GestureRecognizer {
    ; 提交方向所需的最小位移（像素）
    static Threshold := 15

    __New() {
        this.Reset(0, 0)
    }

    ; 重置识别状态，锚点设为 (x, y)
    Reset(x, y) {
        this.anchorX := x
        this.anchorY := y
        this.token := ""
        this.lastDir := ""
    }

    ; 输入新的鼠标位置，维护方向序列
    Feed(x, y) {
        dx := x - this.anchorX
        dy := y - this.anchorY
        if Sqrt(dx * dx + dy * dy) < GestureRecognizer.Threshold
            return

        dir := GestureRecognizer.Classify(dx, dy)
        if dir != this.lastDir {
            this.token .= dir
            this.lastDir := dir
        }
        ; 锚点更新到当前位置，抑制锯齿抖动
        this.anchorX := x
        this.anchorY := y
    }

    ; 返回当前方向序列
    Result() {
        return this.token
    }

    ; 按主导轴归类方向（屏幕坐标 y 向下，dy 为正表示向下）
    static Classify(dx, dy) {
        ax := Abs(dx)
        ay := Abs(dy)
        if ax >= ay
            return dx > 0 ? "R" : "L"
        return dy > 0 ? "D" : "U"
    }
}
