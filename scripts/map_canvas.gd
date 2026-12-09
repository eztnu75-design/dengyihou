class_name MapCanvas extends Control
## 仿真地图（FIX4f，设计 §4）：回合枢纽地图面板的绘画风底图呈现。
## 三层：底图（生图地形+大地标，图内无文字）→ 路线层（沿底图道路
## 走向的折线，四态：实线=可达 / 暗红点划线=健康垫付 / 灰虚线=
## 体力不足 / 灰线=锁定）→ 节点层（地标状态处理 + 地名标签）。
## 费用标牌口径（FIX8 地图排版重设计，用户 2026-12-04 真机反馈
## 「很多无法点击的体力不需要显示」）：标牌只挂「自当前位置出发、
## 当前可点选」的边（state normal/padded，段中点压标牌，垫付时加
## 一行「健康 −Y 可走」）；不可达（unaffordable/locked）与不相邻
## 参考线（plain）一律不挂标牌——费用只在可达标牌一处可读
## （MAP2 右侧列表退役后），图上不再满图压数字。连线本体保留
## （参考线维持退淡细线）。
## 与枢纽共用同一批 RoundSystem 查询（region_locked /
## move_cost / can_afford / pad_for）。右侧列表已退役（MAP2，
## 用户 2026-12-04 真机反馈）：节点本身即按钮——点按走
## press_region（normal 出发，与旧列表按钮的 _on_map_button 路径
## 同一结算；不可达/锁定/当前点只发 region_denied，由枢纽在地图
## 下方文本面板给一句提示，不出发）。桌面键盘：画布可聚焦，
## 方向键/Tab 在节点间移焦（白圈标记），回车/空格确认。
## 对外签名与 P5 版一致（set_map / state_of /
## activate_region），本步只换绘制层；pad_of / edge_state_of /
## cost_of / base_texture 为新增只读探针（F4F 断言用）；
## press_region / focused_region 为 MAP2 新增。
## 节点 state 值域不变：current / normal / unaffordable / locked；
## 垫付可达仍为 normal（另以 node["pad"]>0 标记），保证图/表等价
## 断言与 activate 行为零修订。瓷砖小图标按用户定版不上图。

signal region_pressed(region_id: String)
## 点到不可出发的节点（当前点/体力不足/锁定）：枢纽据此在地图
## 下方文本面板给一句原因提示（MAP2）。
signal region_denied(region_id: String)

const TEX_COUNTY: Texture2D = preload("res://assets/sprites/scene/map_county.png")
const TEX_DUCHENG: Texture2D = preload("res://assets/sprites/scene/map_ducheng.png")

## 地标贴片尺寸（归一化，中心 = 节点 pos；以底图实物为准量测）。
const LANDMARK_SIZE: Dictionary = {
	"school": Vector2(0.13, 0.17), "laojie": Vector2(0.15, 0.15),
	"xiang": Vector2(0.14, 0.16), "county": Vector2(0.21, 0.34),
	"city": Vector2(0.32, 0.44), "laojia": Vector2(0.25, 0.25),
}

## 路线折线拐点（归一化，沿底图道路走向；键为无序地区对 "a|b"）。
const ROUTE_BENDS: Dictionary = {
	"laojie|school": [],
	"laojie|xiang": [Vector2(0.30, 0.60), Vector2(0.45, 0.60)],
	"school|xiang": [Vector2(0.165, 0.55), Vector2(0.30, 0.60), Vector2(0.45, 0.60)],
	"county|laojie": [Vector2(0.30, 0.60), Vector2(0.55, 0.585), Vector2(0.66, 0.53),
		Vector2(0.735, 0.435), Vector2(0.79, 0.33)],
	"county|xiang": [Vector2(0.66, 0.53), Vector2(0.735, 0.435), Vector2(0.79, 0.33)],
	"county|school": [Vector2(0.165, 0.55), Vector2(0.30, 0.60), Vector2(0.55, 0.585),
		Vector2(0.66, 0.53), Vector2(0.735, 0.435), Vector2(0.79, 0.33)],
	"city|laojia": [Vector2(0.21, 0.49), Vector2(0.50, 0.49), Vector2(0.75, 0.49)],
}

const COL_ROUTE_OK := Color(0.98, 0.95, 0.80, 0.95)
const COL_ROUTE_PAD := Color(0.55, 0.12, 0.10, 0.95)
const COL_ROUTE_NO := Color(0.55, 0.55, 0.55, 0.85)
const COL_ROUTE_LOCK := Color(0.45, 0.45, 0.45, 0.65)
const COL_ROUTE_PLAIN := Color(1, 1, 1, 0.16)
const COL_PLATE := Color(0.08, 0.10, 0.09, 0.88)
const COL_PAD_TEXT := Color(1.0, 0.58, 0.48)

## 节点：{id, name, pos(Vector2 归一化中心), state, sub, pad}
## state: current / normal / unaffordable / locked（pad>0 且 normal
## = 健康垫付可达）
var _nodes: Array = []
## 连线：{a, b, cost, state, pad, to}
## state: normal / padded / unaffordable / locked / plain（plain =
## 与当前位置不相邻的参考线）
var _edges: Array = []
## 键盘焦点节点下标（MAP2）：方向键/Tab 循环移焦，白圈绘制；
## -1 = 无节点。set_map 时默认落在第一个可达节点上。
var _focus_idx: int = -1


func _ready() -> void:
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func set_map(nodes: Array, edges: Array) -> void:
	_nodes = nodes
	_edges = edges
	_focus_idx = -1
	for i: int in _nodes.size():
		if String((_nodes[i] as Dictionary).get("state", "")) == "normal":
			_focus_idx = i
			break
	if _focus_idx < 0 and not _nodes.is_empty():
		_focus_idx = 0
	queue_redraw()


## 当前键盘焦点节点的地区 id；无节点返回 ""（MAP2 探针）。
func focused_region() -> String:
	if _focus_idx < 0 or _focus_idx >= _nodes.size():
		return ""
	return String((_nodes[_focus_idx] as Dictionary).get("id", ""))


## 把键盘焦点移到指定节点（MAP2 探针/测试用）；不存在返回 false。
func focus_region(region_id: String) -> bool:
	for i: int in _nodes.size():
		if String((_nodes[i] as Dictionary).get("id", "")) == region_id:
			_focus_idx = i
			queue_redraw()
			return true
	return false


## 某地区节点的当前状态（呈现等价性断言用）；无此节点返回 ""。
func state_of(region_id: String) -> String:
	for node: Dictionary in _nodes:
		if String(node.get("id", "")) == region_id:
			return String(node.get("state", ""))
	return ""


## 某地区节点的健康垫付额（0 = 体力自足或不可达；F4F 探针）。
func pad_of(region_id: String) -> int:
	for node: Dictionary in _nodes:
		if String(node.get("id", "")) == region_id:
			return int(node.get("pad", 0))
	return 0


## 自当前位置出发去某地区的路线呈现态；无此连线返回 ""（F4F 探针）。
func edge_state_of(region_id: String) -> String:
	for edge: Dictionary in _edges:
		if String(edge.get("to", "")) == region_id:
			return String(edge.get("state", ""))
	return ""


## 一条边是否挂费用标牌（FIX8）：仅自当前位置出发且当前可点选
## （normal/padded）。绘制层与断言共用此判定，保证「不可达路线零
## 成本标签」是同一份代码口径。
func _edge_has_plate(edge: Dictionary) -> bool:
	return String(edge.get("state", "")) in ["normal", "padded"]


## 自当前位置出发去某地区的路线是否挂费用标牌（FIX8 探针）。
func plate_for(region_id: String) -> bool:
	for edge: Dictionary in _edges:
		if String(edge.get("to", "")) == region_id:
			return _edge_has_plate(edge)
	return false


## 自当前位置出发去某地区的费用标牌值；无此连线返回 -1（F4F 对账）。
func cost_of(region_id: String) -> int:
	for edge: Dictionary in _edges:
		if String(edge.get("to", "")) == region_id:
			return int(edge.get("cost", -1))
	return -1


## 当前时期应显示的底图（时期一/二县域图、时期三双城图）。
func base_texture() -> Texture2D:
	return TEX_DUCHENG if RoundSystem.period == 3 else TEX_COUNTY


## 模拟点击某节点（测试探针）：仅 normal 态可点，命中则发
## region_pressed 并返回 true。语义保持 P5 原口径（不发 denied），
## UI 路径走 press_region。
func activate_region(region_id: String) -> bool:
	for node: Dictionary in _nodes:
		if String(node.get("id", "")) == region_id:
			if String(node.get("state", "")) != "normal":
				return false
			region_pressed.emit(region_id)
			return true
	return false


## UI 点按某节点（鼠标/键盘/测试共用，MAP2）：normal 态走
## activate_region 出发；当前点/体力不足/锁定不出发、发
## region_denied 让枢纽在下方文本面板给一句原因，返回 false。
func press_region(region_id: String) -> bool:
	for node: Dictionary in _nodes:
		if String(node.get("id", "")) == region_id:
			if String(node.get("state", "")) == "normal":
				return activate_region(region_id)
			region_denied.emit(region_id)
			return false
	return false


## 键盘焦点循环移焦（MAP2）：dir=+1 下一个 / -1 上一个，绕回。
func _move_focus(dir: int) -> void:
	if _nodes.is_empty():
		return
	_focus_idx = posmod(_focus_idx + dir, _nodes.size())
	queue_redraw()


## 底图在画布内的等比适配矩形（1152×648 等比居中，两侧/上下由
## 面板底色承接，设计 §4.2 注）。
func _fit_rect() -> Rect2:
	if size.x <= 0.0 or size.y <= 0.0:
		return Rect2()
	var tex_size := Vector2(1152, 648)
	var scale: float = minf(size.x / tex_size.x, size.y / tex_size.y)
	var drawn := tex_size * scale
	return Rect2((size - drawn) * 0.5, drawn)


func _to_screen(p: Vector2, fit: Rect2) -> Vector2:
	return fit.position + p * fit.size


func _patch_rect(node: Dictionary, fit: Rect2) -> Rect2:
	var center := _to_screen(Vector2(node.get("pos", Vector2(0.5, 0.5))), fit)
	var sz: Vector2 = LANDMARK_SIZE.get(String(node.get("id", "")), Vector2(0.16, 0.18)) * fit.size
	return Rect2(center - sz * 0.5, sz)


func _node_rect(node: Dictionary) -> Rect2:
	var fit := _fit_rect()
	var patch := _patch_rect(node, fit)
	var hit := patch.grow_individual(26, 20, 26, 20)
	hit.size = Vector2(maxf(hit.size.x, 180), maxf(hit.size.y, 120))
	hit.position = patch.get_center() - hit.size * 0.5
	return hit


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() \
			and event.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		for i in range(_nodes.size() - 1, -1, -1):
			var node: Dictionary = _nodes[i]
			if _node_rect(node).has_point(event.position):
				_focus_idx = i
				press_region(String(node.get("id", "")))
				accept_event()
				return
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		# 桌面键盘路径（MAP2）：方向键/Tab 移焦（Shift+Tab 反向），
		# 回车/空格确认焦点节点（语义与点按一致，走 press_region）。
		var key := event as InputEventKey
		match key.keycode:
			KEY_TAB:
				_move_focus(-1 if key.shift_pressed else 1)
				accept_event()
			KEY_RIGHT, KEY_DOWN:
				_move_focus(1)
				accept_event()
			KEY_LEFT, KEY_UP:
				_move_focus(-1)
				accept_event()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				var rid := focused_region()
				if rid != "":
					press_region(rid)
				accept_event()


func _pair_key(a: String, b: String) -> String:
	return (a + "|" + b) if a < b else (b + "|" + a)


## 由连线端点 id 还原折线点列（归一化）：a → 拐点 → b；拐点表按
## a|b 正序存，反向时倒序。
func _route_points(edge: Dictionary, fit: Rect2) -> PackedVector2Array:
	var a_id := String(edge.get("a_id", ""))
	var b_id := String(edge.get("b_id", ""))
	var pts: Array = [Vector2(edge.get("a", Vector2.ZERO))]
	var bends: Array = ROUTE_BENDS.get(_pair_key(a_id, b_id), [])
	if a_id < b_id:
		pts.append_array(bends)
	else:
		for i in range(bends.size() - 1, -1, -1):
			pts.append(bends[i])
	pts.append(Vector2(edge.get("b", Vector2.ZERO)))
	var out := PackedVector2Array()
	for p in pts:
		out.append(_to_screen(p, fit))
	return out


func _draw_dashed(pts: PackedVector2Array, color: Color, width: float,
		pattern: Array) -> void:
	# 沿折线按 pattern（[画, 空, 画, 空...] 循环，px）分段绘制。
	var seg_i := 0
	var remain: float = float(pattern[0])
	var drawing := true
	for s in range(pts.size() - 1):
		var a := pts[s]
		var b := pts[s + 1]
		var total := a.distance_to(b)
		# REV-L7：两路线点重合时 total=0——while 本就跳过，此处显式
		# 守卫把「不除零」写在明面上（审查备注级风险，防御性双保险）。
		if total <= 0.0:
			continue
		var done := 0.0
		while done < total:
			var step: float = minf(remain, total - done)
			var p0 := a.lerp(b, done / total)
			var p1 := a.lerp(b, (done + step) / total)
			if drawing:
				draw_line(p0, p1, color, width)
			done += step
			remain -= step
			if remain <= 0.0:
				seg_i = (seg_i + 1) % pattern.size()
				remain = float(pattern[seg_i])
				drawing = seg_i % 2 == 0


## 折线弧长中点 + 该处走向（标牌沿法线抬离线条用）。
func _polyline_midpoint(pts: PackedVector2Array) -> Array:
	var total := 0.0
	for s in range(pts.size() - 1):
		total += pts[s].distance_to(pts[s + 1])
	var half := total * 0.5
	for s in range(pts.size() - 1):
		var d := pts[s].distance_to(pts[s + 1])
		if half <= d and d > 0.0:
			return [pts[s].lerp(pts[s + 1], half / d), (pts[s + 1] - pts[s]) / d]
		half -= d
	return [pts[pts.size() - 1] if pts.size() > 0 else Vector2.ZERO, Vector2.RIGHT]


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var font: Font = get_theme_default_font()
	var fit := _fit_rect()
	var tex := base_texture()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.12, 0.11, 1))
	draw_texture_rect(tex, fit, false)
	# 节点状态贴片：锁定/体力不足把地标重绘为灰调，垫付为半彩压暗
	# （同一图源同区域重绘，不另备灰图）。
	for node: Dictionary in _nodes:
		var state := String(node.get("state", ""))
		var patch := _patch_rect(node, fit)
		var src := Rect2(patch.position - fit.position, patch.size)
		src.position = src.position / fit.size * Vector2(1152, 648)
		src.size = src.size / fit.size * Vector2(1152, 648)
		if state == "locked" or state == "unaffordable":
			draw_texture_rect_region(tex, patch, src, Color(0.42, 0.42, 0.45))
		elif int(node.get("pad", 0)) > 0:
			draw_texture_rect_region(tex, patch, src, Color(0.80, 0.76, 0.76))
			draw_rect(patch, COL_ROUTE_PAD, false, 2.0)
	# 路线层（压在地标下沿道路走；标牌随后）。
	for edge: Dictionary in _edges:
		var pts := _route_points(edge, fit)
		if pts.size() < 2:
			continue
		match String(edge.get("state", "plain")):
			"normal":
				draw_polyline(pts, COL_ROUTE_OK, 3.5)
			"padded":
				_draw_dashed(pts, COL_ROUTE_PAD, 3.5, [14.0, 5.0, 4.0, 5.0])
			"unaffordable":
				_draw_dashed(pts, COL_ROUTE_NO, 3.0, [8.0, 6.0])
			"locked":
				draw_polyline(pts, COL_ROUTE_LOCK, 2.5)
			_:
				draw_polyline(pts, COL_ROUTE_PLAIN, 1.5)
	# 费用标牌（段中点）：一行费用；垫付加一行健康提示。仅可达边
	# 挂牌（FIX8：不可达/参考线零标牌，判定走 _edge_has_plate）。
	for edge: Dictionary in _edges:
		if not _edge_has_plate(edge):
			continue
		var pts := _route_points(edge, fit)
		if pts.size() < 2:
			continue
		var mid_info := _polyline_midpoint(pts)
		var mid: Vector2 = mid_info[0]
		# 标牌沿走向法线抬离线条 13px（取向上的一侧），免得压线。
		var dir: Vector2 = mid_info[1]
		var normal := Vector2(-dir.y, dir.x)
		if normal.y > 0.0:
			normal = -normal
		mid += normal * 13.0
		var pad := int(edge.get("pad", 0))
		var line1 := "%d 体力" % int(edge.get("cost", 0))
		var lines: Array = [line1]
		if pad > 0:
			lines.append("健康 −%d 可走" % pad)
		var w := 0.0
		for t in lines:
			w = maxf(w, font.get_string_size(String(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
		var plate := Rect2(mid - Vector2(w * 0.5 + 8, lines.size() * 10.0 + 5),
			Vector2(w + 16, lines.size() * 20.0 + 10))
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(6)
		style.bg_color = COL_PLATE
		draw_style_box(style, plate)
		var ty := plate.position.y + 19.0
		for i in lines.size():
			var t := String(lines[i])
			var ts := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
			var col: Color = COL_PAD_TEXT if i > 0 else Color(0.95, 0.93, 0.85)
			draw_string(font, Vector2(mid.x - ts.x * 0.5, ty), t,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
			ty += 20.0
	# 节点层：当前位置光圈 + 键盘焦点白圈（MAP2）+ 地名标签。
	for ni: int in _nodes.size():
		var node: Dictionary = _nodes[ni]
		var state := String(node.get("state", ""))
		var patch := _patch_rect(node, fit)
		if state == "current":
			draw_rect(patch.grow(5), GameUI.COLOR_ACCENT, false, 4.0)
			draw_rect(patch.grow(10), Color(GameUI.COLOR_ACCENT, 0.35), false, 2.0)
		if has_focus() and ni == _focus_idx:
			draw_rect(patch.grow(16), Color(1, 1, 1, 0.95), false, 3.0)
			draw_rect(patch.grow(21), Color(1, 1, 1, 0.35), false, 2.0)
		var name_text := String(node.get("name", ""))
		var sub_text := String(node.get("sub", ""))
		var name_size := font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19)
		var sub_size := Vector2.ZERO
		if sub_text != "":
			sub_size = font.get_string_size(sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		var plate_w := maxf(name_size.x, sub_size.x) + 24.0
		var plate_h := 34.0 + (24.0 if sub_text != "" else 0.0)
		var px := clampf(patch.get_center().x - plate_w * 0.5, 4.0, size.x - plate_w - 4.0)
		var py := patch.position.y + patch.size.y + 6.0
		if py + plate_h > size.y - 4.0:
			py = patch.position.y - plate_h - 6.0
		var plate := Rect2(px, py, plate_w, plate_h)
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.set_border_width_all(2)
		if state == "current":
			style.bg_color = GameUI.COLOR_ACCENT
			style.border_color = GameUI.COLOR_ACCENT_LIGHT
		else:
			style.bg_color = COL_PLATE
			style.border_color = Color(0.45, 0.55, 0.50, 0.8)
			if has_focus() and ni == _focus_idx:
				# 键盘焦点名牌描白边，与地标白圈呼应（MAP2）。
				style.border_color = Color.WHITE
				style.set_border_width_all(3)
		draw_style_box(style, plate)
		var name_color: Color = Color.WHITE if state == "current" else GameUI.COLOR_TEXT
		if state == "unaffordable" or state == "locked":
			name_color = Color(0.55, 0.60, 0.57, 0.9)
		draw_string(font, plate.position + Vector2((plate_w - name_size.x) * 0.5, 24),
			name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, name_color)
		if sub_text != "":
			var sub_color: Color = Color(0.85, 0.90, 0.95) if state == "current" else GameUI.COLOR_MUTED
			if int(node.get("pad", 0)) > 0:
				sub_color = COL_PAD_TEXT
			draw_string(font, plate.position + Vector2((plate_w - sub_size.x) * 0.5, 48),
				sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, sub_color)
