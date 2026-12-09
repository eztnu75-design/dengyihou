extends CharacterBody2D
## 玩家角色：左右走动 + 重力。造型已换像素素材（assets/SPEC.md）：
## Body 是 AnimatedSprite2D，帧在 _ready 里从 assets/sprites/player/ 组装；
## 基准朝向右，左走用 flip_h；走动播 walk（4 帧 8fps），停下切 idle 静止帧。

const SPEED: float = 220.0
const GRAVITY: float = 980.0
const WALK_FPS: float = 8.0

## 对话进行时由街道脚本置 true，冻结移动
var input_locked: bool = false

## 点按走动（2026-12-02 真机反馈改版：不要屏幕按钮，点按即走）。
## 点按经 _unhandled_input 进入——按钮/地图/手机/记事本/暂停菜单等
## UI 已消费的点按不会到达这里；对话中气球自理点按推进，且各导演
## 在对话/面板期间都置 input_locked，本处双保险（input_locked 或
## GameUI.dialogue_active 时不设目标）。
## - 点地面：走向该 x（钳制在可见街面范围 TAP_MIN_X..TAP_MAX_X；
##   现行键盘走动本身没有边界钳制，点按钳制只管点按目标本身）；
## - 点热点（Interactable 区或其标签/摊体附近：判定框左右外扩 40、
##   向上外扩 120 盖住摊体与浮动标签、向下只扩 8 不吞摊位前方的
##   地面点按）：走到该点碰撞区中心，到达且已进入范围时合成一次
##   interact 动作事件，与按 E 走同一条导演路径（_unhandled_input），
##   导演零改动；
## - 行走中再点别处即改目标；键盘轴一有输入立即取消点按目标。
const TAP_MIN_X: float = 56.0
const TAP_MAX_X: float = 1096.0
const TAP_ARRIVE_EPS: float = 8.0
const TAP_SPOT_MARGIN_SIDE: float = 40.0
const TAP_SPOT_MARGIN_TOP: float = 120.0
const TAP_SPOT_MARGIN_BOTTOM: float = 8.0

var _tap_active: bool = false
var _tap_target_x: float = 0.0
var _tap_spot: Interactable = null

## 时期形象（P2）：1=高中（时期一基准，现行二版定妆）/ 2=大学（时期二起）/
## 3=毕业后（时期三）。贴图前缀 player_ / player_uni_ / player_grad_，三套
## 同为原生高 56、显示高 112px，深度带口径不随时期变。章节场景在 tscn
## 里设 export；回合枢纽由 round_hub 按 RoundSystem.period 调 set_era。
@export var era: int = 1

## 深度缩放带（P1b，透视整图场景专用：医院 / 车站 / 老屋）：按横坐标在
## 远端（画面左）与近端（画面右）之间连续缩放 Body，缓解人物与透视
## 背景里的大门/家具同平面并置的违和。脚底锚定：缩放时同步修正
## Body 的 y，使精灵底边恒落在碰撞体底部（地面线），不产生漂移。
## 平视街景不启用（导出开关默认关，各街景 tscn 不设置）。
@export var depth_band_enabled: bool = false
@export var depth_scale_far: float = 0.86
@export var depth_scale_near: float = 1.05
@export var depth_x_min: float = 80.0
@export var depth_x_max: float = 1072.0

@onready var visual: AnimatedSprite2D = $Body


func _ready() -> void:
	add_to_group("player")
	_build_frames()
	_build_label_map()


# FIX10（QA3-03）：标签↔点位关联表（spot_id → {label, rect, center}）。
# 场景内名为 *Label 的 Label 节点，去掉 Label 后缀并归一（小写、去
# 下划线）后与 spot_id 同法归一相等者即配对（BreakfastLabel↔
# breakfast、CountyPetshopLabel↔county_petshop，全场命名一致）。
# 不下探 CanvasLayer 子树（GameUI/气球的标签不是地点招牌）。
# rect/center 在 _ready 建表时缓存——此时标签还是 tscn 著者矩形；
# 之后 GameUI.style_hotspot_label 会 reset_size 把标签缩成字形牌
# （如宠物店牌 128×24 → 82×45，中心不变），著者矩形才是标签的
# 语义占位（QA3 点按落在著者矩形裙边、字形牌之外时被邻家抢走）。
var _label_by_spot_id: Dictionary = {}


func _norm_id(s: String) -> String:
	return s.to_lower().replace("_", "")


func _build_label_map() -> void:
	_label_by_spot_id.clear()
	var labels: Array[Node] = []
	_collect_labels(get_parent(), labels)
	for lab in labels:
		var gr: Rect2 = (lab as Label).get_global_rect()
		_label_by_spot_id[_norm_id(lab.name.trim_suffix("Label"))] = {
			"label": lab, "rect": gr, "center": gr.position + gr.size * 0.5}


func _collect_labels(node: Node, out: Array[Node]) -> void:
	if node == null:
		return
	for child in node.get_children():
		if child is CanvasLayer:
			continue
		if child is Label and child.name.ends_with("Label"):
			out.append(child)
		_collect_labels(child, out)


func _era_prefix() -> String:
	match era:
		2:
			return "player_uni_"
		3:
			return "player_grad_"
		_:
			return "player_"


## 切换时期形象并重建帧（同值重复调用为空操作，可在刷新路径里随便调）。
func set_era(value: int) -> void:
	var next := clampi(value, 1, 3)
	if next == era and visual != null and visual.sprite_frames != null:
		return
	era = next
	if is_node_ready():
		_build_frames()


func _build_frames() -> void:
	var prefix := _era_prefix()
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("idle")
	frames.set_animation_speed("idle", WALK_FPS)
	frames.add_frame("idle", load("res://assets/sprites/player/%sidle_right.png" % prefix))
	frames.add_animation("walk")
	frames.set_animation_speed("walk", WALK_FPS)
	frames.set_animation_loop("walk", true)
	for i in range(4):
		frames.add_frame("walk", load("res://assets/sprites/player/%swalk_right_%d.png" % [prefix, i]))
	visual.sprite_frames = frames
	visual.animation = &"idle"
	visual.frame = 0
	visual.stop()


func _unhandled_input(event: InputEvent) -> void:
	if input_locked or GameUI.dialogue_active:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# 触屏点按经 emulate_mouse_from_touch 转成鼠标事件（同一路径，
		# 不重复处理 ScreenTouch 本体）；桌面鼠标左键同口径。
		# 坐标取事件自带 position 经画布变换换算（不用视口鼠标位：
		# 合成事件不更新它，真机点按也以事件坐标为准）。
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			request_tap(get_canvas_transform().affine_inverse() * mb.position)


## 点按入口（测试可直调）：按世界坐标定目标——命中热点则记下该点，
## 目标 x 为热点站位；否则为点按处。均钳制在可见街面范围。
func request_tap(world_pos: Vector2) -> void:
	if input_locked or GameUI.dialogue_active:
		return
	_tap_spot = _spot_at(world_pos)
	# 目标取碰撞区中心而非 Area2D 原点：部分点（如修车摊）碰撞形状
	# 带偏移，原点不在可进入范围内，走到原点永远进不了区。
	var goal: float = _spot_center(_tap_spot).x if _tap_spot != null else world_pos.x
	_tap_target_x = clampf(goal, TAP_MIN_X, TAP_MAX_X)
	_tap_active = true
	_check_tap_arrival()


## 热点碰撞区中心（无碰撞子节点时退回原点）。
func _spot_center(spot: Interactable) -> Vector2:
	for child in spot.get_children():
		if child is CollisionShape2D:
			return (child as CollisionShape2D).global_position
	return spot.global_position


func has_tap_target() -> bool:
	return _tap_active


func tap_target_x() -> float:
	return _tap_target_x


func _clear_tap() -> void:
	_tap_active = false
	_tap_spot = null


## 命中判定分两层（FIX10 QA3-03）：
## 第一层（标签语义层）：点落在某个可见点位标签的著者矩形内 → 该
## 点位胜出。QA3 实测：县里三家标签横排，宠物店标签左右裙边落在
## 邻家点位外扩圈内、按点距裁决被打工店/街道抢走（站打工店门口点
## 宠物店标签开出打工店面板；QA2 两次宠物店入店失败同源；FIX10
## 云端实测 (270,308)→打工店、(390,308)→街面复现）。标签即招牌，
## 点招牌进招牌那家。多标签重叠（横排相邻约 8px）取中心最近。
## 第二层（原行为不变）：点落在碰撞矩形（外扩标签边距）内即算点
## 中；多点命中取离点按处最近者。不可见的点跳过。
func _spot_at(world_pos: Vector2) -> Interactable:
	var inv: Transform2D = get_canvas_transform().affine_inverse()
	var lab_best: Interactable = null
	var lab_best_d: float = INF
	for node in get_tree().get_nodes_in_group("interactables"):
		var lspot := node as Interactable
		if lspot == null or not lspot.is_visible_in_tree():
			continue
		var entry: Dictionary = _label_by_spot_id.get(_norm_id(lspot.spot_id), {})
		if entry.is_empty():
			continue
		var lab: Label = entry.get("label", null)
		if lab == null or not lab.is_visible_in_tree():
			continue
		var gr: Rect2 = entry.get("rect", Rect2())
		var tl: Vector2 = inv * gr.position
		var br: Vector2 = inv * (gr.position + gr.size)
		if not Rect2(tl, br - tl).has_point(world_pos):
			continue
		var d: float = world_pos.distance_squared_to(inv * (entry.get("center", Vector2.ZERO) as Vector2))
		if d < lab_best_d:
			lab_best_d = d
			lab_best = lspot
	if lab_best != null:
		return lab_best
	var best: Interactable = null
	var best_dist: float = INF
	for node in get_tree().get_nodes_in_group("interactables"):
		var spot := node as Interactable
		if spot == null or not spot.is_visible_in_tree():
			continue
		var shape_node: CollisionShape2D = null
		for child in spot.get_children():
			if child is CollisionShape2D:
				shape_node = child
				break
		if shape_node == null:
			continue
		var half := Vector2(85.0, 60.0)
		if shape_node.shape is RectangleShape2D:
			half = (shape_node.shape as RectangleShape2D).size * 0.5 \
				* shape_node.global_scale.abs()
		var rect := Rect2(shape_node.global_position - half, half * 2.0)
		if rect.grow_individual(TAP_SPOT_MARGIN_SIDE, TAP_SPOT_MARGIN_TOP,
				TAP_SPOT_MARGIN_SIDE, TAP_SPOT_MARGIN_BOTTOM).has_point(world_pos):
			var dist: float = world_pos.distance_to(shape_node.global_position)
			if dist < best_dist:
				best_dist = dist
				best = spot
	return best


## 到达结算：目标达成且 pending 热点已进入范围 → 合成 interact
## 动作事件（pressed + released 一对），导演按 E 的路径原样触发。
func _check_tap_arrival() -> void:
	if not _tap_active:
		return
	if absf(_tap_target_x - global_position.x) > TAP_ARRIVE_EPS:
		return
	var spot := _tap_spot
	_clear_tap()
	if spot != null and spot.player_inside:
		var press := InputEventAction.new()
		press.action = &"interact"
		press.pressed = true
		get_viewport().push_input(press)
		var release := InputEventAction.new()
		release.action = &"interact"
		release.pressed = false
		get_viewport().push_input(release)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	var direction: float = 0.0
	if input_locked:
		_clear_tap()
	else:
		var axis: float = Input.get_axis("move_left", "move_right")
		if axis != 0.0:
			# 键盘一动即取消点按目标（双输入不打架）。
			_clear_tap()
			direction = axis
		elif _tap_active:
			var dx: float = _tap_target_x - global_position.x
			if absf(dx) <= TAP_ARRIVE_EPS:
				_check_tap_arrival()
			else:
				direction = signf(dx)
	velocity.x = direction * SPEED
	move_and_slide()
	_update_visual(direction)
	if depth_band_enabled:
		_apply_depth_band()


## 深度缩放带：原生高 56 的精灵在 scale 2*s 下显示高 112*s；
## 底边须恒在 +26（碰撞体半高），故中心 y = 26 - 56*s（s=1 时即 tscn 的 -30）。
func _apply_depth_band() -> void:
	# REV-L6：除数守卫——导出值被误配为相等时 span=0 会除零出
	# inf/nan 污染缩放；span<=0 时按带左端（t=0）处理。
	var span: float = depth_x_max - depth_x_min
	var t: float = clampf(
		(global_position.x - depth_x_min) / span, 0.0, 1.0) if span > 0.0 else 0.0
	var s: float = lerpf(depth_scale_far, depth_scale_near, t)
	visual.scale = Vector2(2.0 * s, 2.0 * s)
	visual.position.y = 26.0 - 56.0 * s


func _update_visual(direction: float) -> void:
	if direction != 0.0:
		visual.flip_h = direction < 0.0
		if visual.animation != &"walk" or not visual.is_playing():
			visual.play(&"walk")
	elif visual.animation != &"idle" or visual.is_playing():
		visual.animation = &"idle"
		visual.frame = 0
		visual.stop()
