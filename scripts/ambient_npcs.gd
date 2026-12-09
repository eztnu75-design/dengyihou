class_name AmbientNpcs
extends Node2D
## 环境 NPC 系统（P3，2026-12-01）——氛围路人：只负责「活气」，不承担任何玩法。
##
## 底本：品质打磨方案第三节（三类行为模板 + 密度表 + 路人降饱和）。
## 硬约束（与约束 A 同源）：本系统不读写 StoryState / StatsSystem /
## RoundSystem，不置任何旗标、不产出任何数值、不注册互动点、无碰撞体；
## 路人不可交互、不挡路（节点挂在 BgSprite 之后、剧情精灵之前，横穿者
## 视觉上从剧情人物身后 passing，不占互动层）。
##
## 三类行为模板：
##   static 定点生活：原地站立，呼吸式微 bob（±1px）+ 偶尔换一帧姿势；
##   cross  横穿：沿街面匀速走过（双帧踏步），走出画面后从对侧画外
##          绕回续行（画外间隙 0–240px 以距离计，缺席时长与旧 3–9 秒
##          等待同量级；FIX5 改：旧「重生等待态」会冻结 position 3–9 秒
##          且被演出模式连计时一并冻结，是真机「行走卡死」观感与
##          P3 dx=0.0 flake 的同源机制，已废除）；分前道（脚线 450）
##          与后道（脚线 434、scale ×0.92、略压暗，造纵深；条目可用
##          lane_y（横穿）/ feet_y（定点/聊天）覆盖脚线——学校背景的
##          画内坪面带在 480–500，比全局 450 低约 30px，全员锚 450 会
##          悬于坪面后沿之上（FIX7 2026-12-04 网格量测实证，取代
##          FIX5 仅对抽象 SC0 带的 446 口径）：school_p1 站立 488 /
##          前道 492 / 后道 484，均落坪面带内）；
##   pair   成对聊天：两人相对而立，头顶周期性冒一个「…」小气泡
##          （无声，不走对话系统、不抢气泡）。
## 演出秩序：对话开始（DialogueManager.dialogue_started）自动进入
## performance_mode——横穿者停步、气泡收起；对话结束自动恢复。导演也可
## 直接调 set_performance_mode / set_ambient_visible 一键控制。
##
## 密度：同屏上限 MAX_ON_SCREEN 人（pair 计 2 人），超出截断并告警。
## 透视场景（医院/车站/老屋）条目带 depth=true：缩放按 SC0 深度带公式
## s(x)=0.86+0.19·(x−80)/992 与静态剧情 NPC 同口径定标。
##
## 用法：章节场景在 tscn 里挂本节点并设 preset；回合枢纽不设 preset，
## 由 round_hub 在 _apply_region_visuals 里调 set_hub_context(place, period)。

const MAX_ON_SCREEN: int = 6
const TEX_DIR: String = "res://assets/sprites/ambient/"
const GROUND_Y: float = 450.0
const BACK_LANE_Y: float = 434.0
const SCREEN_W: float = 1152.0

## 章节场景预设（密度表见 SPEC「环境 NPC 表」）。条目字段：
## figure 形象名 / behavior static|cross|pair / x 站位（pair 为左位）/
## partner pair 右位形象 / gap pair 间距 / dir cross 方向 / speed 速度 /
## lane "front"|"back" / lane_y 横穿脚线覆盖 / feet_y 定点与聊天脚线
## 覆盖 / depth 是否走深度带缩放 / flip 静态朝向翻转。
const PRESETS: Dictionary = {
	"act1_street": [
		{"figure": "diner", "behavior": "static", "x": 452.0},
		{"figure": "elder", "behavior": "static", "x": 180.0},
		{"figure": "worker", "behavior": "pair", "partner": "auntie", "x": 92.0, "gap": 46.0},
		{"figure": "kid", "behavior": "cross", "dir": 1, "speed": 55.0, "lane": "front"},
		{"figure": "auntie", "behavior": "cross", "dir": -1, "speed": 38.0, "lane": "back"},
	],
	"act2_street": [
		{"figure": "diner", "behavior": "static", "x": 452.0},
		{"figure": "elder", "behavior": "static", "x": 180.0},
		{"figure": "worker", "behavior": "pair", "partner": "auntie", "x": 92.0, "gap": 46.0},
		{"figure": "kid", "behavior": "cross", "dir": 1, "speed": 55.0, "lane": "front"},
		{"figure": "auntie", "behavior": "cross", "dir": -1, "speed": 38.0, "lane": "back"},
	],
	"act3_street": [
		{"figure": "elder", "behavior": "static", "x": 120.0},
		{"figure": "worker", "behavior": "cross", "dir": -1, "speed": 48.0, "lane": "front"},
	],
	"act5_street": [
		{"figure": "diner", "behavior": "static", "x": 452.0},
		{"figure": "worker", "behavior": "static", "x": 200.0},
		{"figure": "traveler", "behavior": "static", "x": 1085.0},
		{"figure": "auntie", "behavior": "cross", "dir": 1, "speed": 40.0, "lane": "back"},
		{"figure": "kid", "behavior": "cross", "dir": -1, "speed": 58.0, "lane": "front"},
	],
	"act6_street": [
		{"figure": "elder", "behavior": "static", "x": 120.0},
		{"figure": "traveler", "behavior": "static", "x": 1085.0},
		{"figure": "worker", "behavior": "cross", "dir": 1, "speed": 42.0, "lane": "back"},
	],
	"act4_hospital": [
		{"figure": "worker", "behavior": "static", "x": 250.0, "depth": true},
		{"figure": "traveler", "behavior": "static", "x": 620.0, "depth": true},
		{"figure": "auntie", "behavior": "cross", "dir": 1, "speed": 26.0, "lane": "front", "depth": true},
	],
	"act5_hospital": [
		{"figure": "auntie", "behavior": "static", "x": 250.0, "depth": true},
		{"figure": "worker", "behavior": "static", "x": 620.0, "depth": true},
	],
	"act6_hospital": [
		{"figure": "worker", "behavior": "static", "x": 200.0, "depth": true},
		{"figure": "auntie", "behavior": "static", "x": 500.0, "depth": true},
	],
	"school_p1": [
		{"figure": "kid", "behavior": "static", "x": 300.0, "feet_y": 488.0},
		{"figure": "kid", "behavior": "cross", "dir": 1, "speed": 55.0, "lane": "front", "lane_y": 492.0},
		{"figure": "kid", "behavior": "cross", "dir": -1, "speed": 50.0, "lane": "back", "lane_y": 484.0},
		{"figure": "kid", "behavior": "pair", "partner": "kid", "x": 700.0, "gap": 40.0, "feet_y": 488.0},
	],
	"county_p1": [
		{"figure": "traveler", "behavior": "static", "x": 985.0},
		{"figure": "elder", "behavior": "static", "x": 800.0},
		{"figure": "diner", "behavior": "static", "x": 300.0},
		{"figure": "worker", "behavior": "cross", "dir": -1, "speed": 48.0, "lane": "front"},
		{"figure": "auntie", "behavior": "pair", "partner": "worker", "x": 560.0, "gap": 46.0},
	],
	"county_p2": [
		{"figure": "traveler", "behavior": "static", "x": 985.0},
		{"figure": "elder", "behavior": "static", "x": 800.0},
		{"figure": "diner", "behavior": "static", "x": 300.0},
		{"figure": "worker", "behavior": "cross", "dir": -1, "speed": 48.0, "lane": "front"},
		{"figure": "auntie", "behavior": "pair", "partner": "worker", "x": 560.0, "gap": 46.0},
	],
	"city_p3": [
		{"figure": "worker", "behavior": "pair", "partner": "worker", "x": 850.0, "gap": 46.0},
		{"figure": "auntie", "behavior": "static", "x": 255.0},
		{"figure": "traveler", "behavior": "static", "x": 428.0},
		{"figure": "worker", "behavior": "cross", "dir": -1, "speed": 52.0, "lane": "front"},
	],
	"act5_station": [
		{"figure": "traveler", "behavior": "static", "x": 300.0, "depth": true},
		{"figure": "traveler", "behavior": "static", "x": 550.0, "depth": true},
		{"figure": "diner", "behavior": "static", "x": 368.0, "depth": true},
		{"figure": "traveler", "behavior": "pair", "partner": "auntie", "x": 950.0, "gap": 46.0, "depth": true},
		{"figure": "worker", "behavior": "cross", "dir": -1, "speed": 40.0, "lane": "front", "depth": true},
	],
}

## 章节场景用：tscn 里设 preset 名，_ready 自动装配。回合枢纽留空。
@export var preset: String = ""

var performance_mode: bool = false
var figure_count: int = 0

## 演出冻结连续时长（FIX5 自恢复）：dialogue_ended 若因任何异常路径
## 漏达，冻结会在超时核查后自动释放，氛围层不会被永久锁死；核查时
## 气泡仍在场（正常长对话）则继续冻结，不误放。
var _perf_time: float = 0.0
const PERF_TIMEOUT: float = 240.0

var _figures: Array[Dictionary] = []
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if DialogueManager != null:
		if not DialogueManager.dialogue_started.is_connected(_on_dialogue_started):
			DialogueManager.dialogue_started.connect(_on_dialogue_started)
		if not DialogueManager.dialogue_ended.is_connected(_on_dialogue_ended):
			DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	if preset != "":
		apply_preset(preset)


## 当前场景内是否有对话气泡在场（演出冻结自恢复的存活判据）。
func _dialogue_balloon_alive() -> bool:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return false
	var stack: Array[Node] = [scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.scene_file_path.to_lower().contains("balloon"):
			return true
		for c in n.get_children():
			stack.append(c)
	return false


func _on_dialogue_started(_resource: DialogueResource) -> void:
	set_performance_mode(true)


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	set_performance_mode(false)


## 演出模式：横穿停步、聊天小气泡收起（定点人物保留呼吸感，不抢戏）。
func set_performance_mode(on: bool) -> void:
	performance_mode = on
	_perf_time = 0.0
	if on:
		for f in _figures:
			if f.has("bubble"):
				(f["bubble"] as CanvasItem).visible = false


## 导演一键隐藏/恢复全部氛围 NPC。
func set_ambient_visible(on: bool) -> void:
	visible = on
	set_process(on)


func apply_preset(name: String) -> void:
	configure(PRESETS.get(name, []))


## 回合枢纽入口：按呈现模式与时期选密度（时期三老街明显变空——
## 「人越来越少」与黑板已空、母亲不在场同调，见 SPEC 密度表）。
func set_hub_context(place_mode: String, period: int) -> void:
	match place_mode:
		"street":
			match period:
				1:
					apply_preset("act1_street")
				2:
					apply_preset("act5_street")
				_:
					apply_preset("act6_street")
		"hospital":
			if period == 3:
				apply_preset("act6_hospital")
			else:
				apply_preset("act4_hospital")
		"station":
			apply_preset("act5_station")
		"school":
			apply_preset("school_p1")
		"county":
			if period == 2:
				apply_preset("county_p2")
			else:
				apply_preset("county_p1")
		"city":
			apply_preset("city_p3")
		_:
			configure([])


## 按条目表重建全部氛围 NPC（幂等：先清旧子节点）。pair 计 2 人，
## 总数超 MAX_ON_SCREEN 时按条目顺序截断并 push_warning。
func configure(entries: Array) -> void:
	for child in get_children():
		child.queue_free()
	_figures.clear()
	figure_count = 0
	for entry in entries:
		var e: Dictionary = entry
		var need: int = 2 if String(e.get("behavior", "static")) == "pair" else 1
		if figure_count + need > MAX_ON_SCREEN:
			push_warning("AmbientNpcs: 密度超上限 %d 人，条目被截断：%s" % [MAX_ON_SCREEN, str(e)])
			continue
		match String(e.get("behavior", "static")):
			"pair":
				_spawn_pair(e)
			"cross":
				_spawn_cross(e)
			_:
				_spawn_static(e)


func _tex(figure: String, pose: int) -> Texture2D:
	return load(TEX_DIR + "amb_%s_%d.png" % [figure, pose]) as Texture2D


func _depth_scale(x: float) -> float:
	var t: float = clampf((x - 80.0) / 992.0, 0.0, 1.0)
	return 0.86 + 0.19 * t


func _make_sprite(figure: String, feet: Vector2, depth: bool, lane_back: bool) -> Sprite2D:
	var tex: Texture2D = _tex(figure, 0)
	var spr := Sprite2D.new()
	spr.texture = tex
	var s: float = 2.0
	if depth:
		s *= _depth_scale(feet.x)
	if lane_back:
		s *= 0.92
	spr.scale = Vector2(s, s)
	# REV-L4：贴图缺失（_tex 返回 null）时按标准身高 56 定位，不再
	# 对 null 解引用 get_height；精灵本体无贴图即不可见，不崩。
	var tex_h: float = tex.get_height() if tex != null else 56.0
	spr.position = Vector2(feet.x, feet.y - tex_h * s * 0.5)
	if lane_back:
		spr.modulate = Color(0.88, 0.88, 0.92, 1.0)
	add_child(spr)
	return spr


func _register(spr: Sprite2D, figure: String, behavior: String, feet_y: float, extra: Dictionary = {}) -> void:
	var rec: Dictionary = {
		"sprite": spr, "figure": figure, "behavior": behavior,
		"base_y": spr.position.y, "feet_y": feet_y,
		"phase": _rng.randf_range(0.0, TAU),
		"frame_timer": _rng.randf_range(0.4, 1.6),
		"pose": 0,
	}
	for k in extra.keys():
		rec[k] = extra[k]
	_figures.append(rec)
	figure_count += 1


func _spawn_static(e: Dictionary) -> void:
	# 脚线可按条目覆盖（feet_y）：背景画内地面带与全局 450 不一致的
	# 场景用（学校 FIX7）；缺省仍 GROUND_Y。
	var feet := Vector2(float(e.get("x", 100.0)), float(e.get("feet_y", GROUND_Y)))
	var spr := _make_sprite(String(e["figure"]), feet, bool(e.get("depth", false)), false)
	spr.flip_h = bool(e.get("flip", false))
	_register(spr, String(e["figure"]), "static", feet.y)


func _spawn_pair(e: Dictionary) -> void:
	var x: float = float(e.get("x", 100.0))
	var gap: float = float(e.get("gap", 46.0))
	var depth: bool = bool(e.get("depth", false))
	var feet_y: float = float(e.get("feet_y", GROUND_Y))
	var left := _make_sprite(String(e["figure"]), Vector2(x, feet_y), depth, false)
	var right := _make_sprite(String(e["partner"]), Vector2(x + gap, feet_y), depth, false)
	right.flip_h = true
	# 小气泡：两人头顶中点，周期性出现/消失（无声省略号）。
	var bubble := Label.new()
	bubble.text = "…"
	bubble.add_theme_font_size_override("font_size", 15)
	bubble.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88, 0.9))
	bubble.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	bubble.add_theme_constant_override("shadow_offset_x", 1)
	bubble.add_theme_constant_override("shadow_offset_y", 1)
	var head_y: float = feet_y - left.texture.get_height() * left.scale.y - 26.0
	bubble.position = Vector2(x + gap * 0.5 - 6.0, head_y)
	bubble.visible = false
	add_child(bubble)
	var rec_extra: Dictionary = {"bubble": bubble, "bubble_timer": _rng.randf_range(1.0, 4.0), "bubble_on": false}
	_register(left, String(e["figure"]), "pair", feet_y, rec_extra)
	_register(right, String(e["partner"]), "pair", feet_y,
		{"bubble_timer": -1.0, "bubble_on": false})


func _spawn_cross(e: Dictionary) -> void:
	var back: bool = String(e.get("lane", "front")) == "back"
	# 后道脚线可按场景覆盖（lane_y）：平地场景 434 无地面参照会悬空（FIX5）。
	var feet_y: float = float(e.get("lane_y", BACK_LANE_Y if back else GROUND_Y))
	var dir: int = int(e.get("dir", 1))
	var start_x: float = -60.0 if dir > 0 else SCREEN_W + 60.0
	# 初始相位错开：从画面内随机位置出发，避免开场全员挤在入口。
	start_x = _rng.randf_range(60.0, SCREEN_W - 60.0)
	var spr := _make_sprite(String(e["figure"]), Vector2(start_x, feet_y),
		bool(e.get("depth", false)), back)
	spr.flip_h = dir < 0
	_register(spr, String(e["figure"]), "cross", feet_y, {
		"dir": dir,
		"speed": float(e.get("speed", 40.0)),
		"depth": bool(e.get("depth", false)),
		"back": back,
		"step_timer": 0.0,
		"last_x": start_x,
		"still_time": 0.0,
	})


func _process(delta: float) -> void:
	_time += delta
	# 演出冻结自恢复（FIX5）：连续冻结超 PERF_TIMEOUT 后核查气泡存活——
	# 还在场是正常长对话，继续冻结并重新计时；不在场判定 dialogue_ended
	# 漏达，自动释放。
	if performance_mode:
		_perf_time += delta
		if _perf_time > PERF_TIMEOUT:
			if _dialogue_balloon_alive():
				_perf_time = 0.0
			else:
				push_warning("AmbientNpcs: 演出冻结超时自恢复（dialogue_ended 疑似漏达）")
				set_performance_mode(false)
	for f in _figures:
		var spr: Sprite2D = f["sprite"]
		match String(f["behavior"]):
			"cross":
				_update_cross(f, spr, delta)
			"pair":
				_update_bob(f, spr, delta)
				_update_bubble(f, delta)
			_:
				_update_bob(f, spr, delta)


## 定点/聊天：呼吸 bob ±1px + 每 1.2–2.4 秒换一帧姿势（站立/迈步帧交替，
## 幅度小到只像重心转移）。
func _update_bob(f: Dictionary, spr: Sprite2D, delta: float) -> void:
	spr.position.y = float(f["base_y"]) + sin(_time * 1.3 + float(f["phase"])) * 1.0
	# REV-L3：用调用方 _process 的 delta，不再自行 get_process_delta_time
	# （两处时间源在暂停/时标变化时会漂移，口径统一到帧 delta）。
	f["frame_timer"] = float(f["frame_timer"]) - delta
	if float(f["frame_timer"]) <= 0.0:
		f["frame_timer"] = _rng.randf_range(1.2, 2.4)
		f["pose"] = 1 - int(f["pose"])
		spr.texture = _tex(String(f["figure"]), int(f["pose"]))


func _update_bubble(f: Dictionary, delta: float) -> void:
	if not f.has("bubble"):
		return
	if performance_mode:
		return
	f["bubble_timer"] = float(f["bubble_timer"]) - delta
	if float(f["bubble_timer"]) <= 0.0:
		var on: bool = not bool(f["bubble_on"])
		f["bubble_on"] = on
		(f["bubble"] as CanvasItem).visible = on
		f["bubble_timer"] = _rng.randf_range(2.0, 3.0) if on else _rng.randf_range(3.5, 7.0)


## 横穿者绕回到对侧画外（续行间隙以距离计，随机 0–240px）。
func _wrap_cross(f: Dictionary, spr: Sprite2D) -> void:
	var dir: int = int(f["dir"])
	var gap: float = _rng.randf_range(0.0, 240.0)
	spr.position.x = (-80.0 - gap) if dir > 0 else (SCREEN_W + 80.0 + gap)
	f["last_x"] = spr.position.x
	f["still_time"] = 0.0


func _update_cross(f: Dictionary, spr: Sprite2D, delta: float) -> void:
	# 演出模式整体冻结（停步）：绕回续行无计时状态可冻，不再有旧口径
	# 「重生计时被演出冻结拉长缺席」的问题（FIX5）。
	if performance_mode:
		return
	var dir: int = int(f["dir"])
	spr.position.x += dir * float(f["speed"]) * delta
	# 踏步：双帧交替（0.26 秒一换）。
	f["step_timer"] = float(f["step_timer"]) + delta
	if float(f["step_timer"]) >= 0.26:
		f["step_timer"] = 0.0
		f["pose"] = 1 - int(f["pose"])
		spr.texture = _tex(String(f["figure"]), int(f["pose"]))
	if bool(f.get("depth", false)):
		var s: float = 2.0 * _depth_scale(spr.position.x) * (0.92 if bool(f["back"]) else 1.0)
		spr.scale = Vector2(s, s)
		spr.position.y = float(f["feet_y"]) - spr.texture.get_height() * s * 0.5
	# 看门狗（FIX5）：非演出态下单体持续 5 秒位移 ≈0（任何未知异常）
	# 即绕回重入——「永不永久停滞」由构造保证，不靠采样解释。
	if absf(spr.position.x - float(f.get("last_x", spr.position.x))) < 0.01:
		f["still_time"] = float(f.get("still_time", 0.0)) + delta
		if float(f["still_time"]) > 5.0:
			push_warning("AmbientNpcs: 横穿者异常停滞自恢复（figure=%s）" % String(f["figure"]))
			_wrap_cross(f, spr)
	else:
		f["still_time"] = 0.0
	f["last_x"] = spr.position.x
	# 越界判定必须按方向分边（FIX5 全量实证）：绕回落点在入场侧画外
	# （dir>0 落 −80−gap），若不分边，下一帧 x<−80 会立刻再触发绕回、
	# 位置被反复重掷随机数，横穿者在画外钉住数秒（采样偶合即假卡死，
	# F5-stall-longrun 全量 1 败的真因）。只在穿出对侧时才绕回。
	if (dir > 0 and spr.position.x > SCREEN_W + 80.0) \
			or (dir < 0 and spr.position.x < -80.0):
		_wrap_cross(f, spr)
