class_name FavorBar
extends Control
## 好感五格条·绘制版（FIN 收官小修，2026-12-03）：替代旧 ▓/░ 字符
## 格——像素字体下字符格呈点阵渲染、格位含混，改用 _draw 绘制格子：
## 恒 5 格、每格 16×16、间隔 4，满格搪瓷蓝填充 + 浅蓝描边，空格深底
## + 灰绿描边，坐标全整数、格位清晰可数。
## 语义与字符版一字不变：满格数 = 档位等级数（level 0 全空、level 4
## 四满一空）；恒五格不为苏阳改分母（其供给上限 8、L2 见顶，格子到
## 不了四格是如实呈现）。呈现专用：不读账本、由调用方 set_level 喂值。

const CELLS: int = 5
const CELL_SIZE: float = 16.0
const GAP: float = 4.0
const COLOR_FILLED: Color = Color(0.122, 0.373, 0.659) # 搪瓷蓝 #1F5FA8
const COLOR_FILLED_BORDER: Color = Color(0.45, 0.63, 0.86)
const COLOR_EMPTY: Color = Color(0.10, 0.14, 0.13)
const COLOR_EMPTY_BORDER: Color = Color(0.62, 0.70, 0.66)

var level: int = 0


func _init() -> void:
	custom_minimum_size = Vector2(
		CELLS * CELL_SIZE + (CELLS - 1) * GAP, CELL_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_level(value: int) -> void:
	level = clampi(value, 0, CELLS)
	queue_redraw()


## 满格数（断言与调用方共用口径：恒等于喂入的档位等级数）。
func filled_count() -> int:
	return level


func cell_count() -> int:
	return CELLS


## 第 i 格的绘制矩形（整数坐标，断言可逐格核对格位）。
func cell_rect(i: int) -> Rect2:
	return Rect2(i * (CELL_SIZE + GAP), 0, CELL_SIZE, CELL_SIZE)


func _draw() -> void:
	for i in CELLS:
		var rect := cell_rect(i)
		if i < level:
			draw_rect(rect, COLOR_FILLED)
			draw_rect(rect, COLOR_FILLED_BORDER, false, 2.0)
		else:
			draw_rect(rect, COLOR_EMPTY)
			draw_rect(rect, COLOR_EMPTY_BORDER, false, 2.0)
