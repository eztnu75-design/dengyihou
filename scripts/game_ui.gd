extends Node
## 游戏 UI 中枢 —— autoload 名 GameUI（P5「UI 改善余部」，2026-12-01）。
##
## 三件职责，全部是 UI 层状态，不碰剧情/数值：
## 1. 设置：文字速度 / 主音量 / 全屏，持久化到 user://settings.cfg
##    （ConfigFile），启动时加载并应用（音量 → AudioServer 主总线，
##    全屏 → DisplayServer 窗口模式；文字速度由自建气球逐行读取）。
## 2. 对话回看日志：接 DialogueManager.got_dialogue 逐行记录本场景内
##    已播出的对话（角色名 + 文本）；场景切换即清空——只记已播、
##    不预取未播内容，天然不剧透。回看面板在 PauseLayer。
## 3. 存档槽位元信息：slot_info / slot_summary_text 供标题画面与暂停
##    菜单共用同一口径渲染 3 个槽位（时期/回合或章节、保存时间、
##    通关与结局状态、legacy 标记）；只读窥档，不改任何系统状态。
##
## 另持有 dialogue_active 全局口径（接 DM 的 started/ended 信号），
## 供 PauseLayer 做「对话中不误触」守卫——与 QA1 在各导演里落地的
## dialogue_active 守卫同一语义，只是这里是 UI 层的一份镜像。

signal settings_changed

const SETTINGS_PATH: String = "user://settings.cfg"

## UI 规范（P5 定版，要点同步 README「UI 规范」节）：
## 面板底取街景暗部色、点缀取搪瓷蓝 #1F5FA8、正文暖白、次级灰绿；
## 字号阶梯 标题 32 / 正文 20 / 小字 16。
const COLOR_PANEL: Color = Color(0.10, 0.14, 0.13, 0.98)
const COLOR_ACCENT: Color = Color(0.122, 0.373, 0.659) # 搪瓷蓝 #1F5FA8
const COLOR_ACCENT_LIGHT: Color = Color(0.45, 0.63, 0.86)
const COLOR_TEXT: Color = Color(0.93, 0.92, 0.89)
const COLOR_MUTED: Color = Color(0.62, 0.70, 0.66)
const FONT_TITLE: int = 32
const FONT_BODY: int = 20
const FONT_SMALL: int = 16

## 移动端尺寸规范（FIX4a 定版，设计 §1.2，1440×648 设计 px）：
## 主行动高 ≥64、次级/列表行 ≥52、HUD ≥64×56、分配 +/- ≥64×56、
## 返回键 ≥104×52、热点标签底板高 ≥40。热区既有达标项不回退。
const SIZE_MAIN_ACTION_H: float = 64.0
const SIZE_ROW_H: float = 52.0
const SIZE_BACK_MIN: Vector2 = Vector2(104, 52)
const BACK_TEXT: String = "← 返回"

## 文字速度倍率（气球打字机 seconds_per_step = 0.02 / text_speed）。
var text_speed: float = 1.0
## 主音量 0..1（线性，应用时转 dB）。
var volume: float = 0.8
## 全屏开关。
var fullscreen: bool = false
## 消息声静音（E6，扩充方案 §6.2）：只压 SFX 总线（消息 ding、打字声、
## 按钮声），不动 BGM/氛围。与三项基础设置同存 settings.cfg；手机
## 设置页是它的主入口，暂停菜单不重复挂。
var sfx_muted: bool = false

## 当前是否有对话在播（DM 信号镜像，PauseLayer 守卫用）。
var dialogue_active: bool = false
## 本场景已播对话日志（「角色：文本」或纯文本旁白行）。
var dialogue_log: Array[String] = []

var _log_scene: Node = null

# --- 数值浮字通道（G1，成长设计稿 §9.2-2）---
## 全作统一一条：StatsSystem.stat_delta 与 RoundSystem.health_delta
## 是唯二入口（结算本体不动，只在信号旁挂呈现）。深色底板小标签、
## 1.2 秒上浮淡出、无音效；同时最多 2 行，排队中的同项增量合并。
## 呈现只发生在游戏场景（章节街景/回合街景）；分配/标题/清单/测试
## 台等场景只记 float_event_log 不出字（断言与后续步接线共用此账）。
signal float_shown(text: String)

const FLOAT_DURATION: float = 1.2
const FLOAT_MAX_ACTIVE: int = 2
const FLOAT_TOP_Y: float = 118.0
const FLOAT_ROW_H: float = 38.0

## 浮字低锚（QA2-10）：章节商店卡打开期间由导演置 true，浮字改走
## 屏幕下方中央避开商店卡顶部返回条；导演在关店与 _ready 复位。
static var float_low_anchor: bool = false
## 浮字事件账：{kind: "stat"/"health", id, delta, text}，只记真的
## 发生过的增减（钳制吃掉的部分不记——信号侧已按实际增量发）。
var float_event_log: Array = []
var _float_layer: CanvasLayer = null
var _float_root: Control = null
var _float_active: Array = [] # [{node: PanelContainer}]
var _float_pending: Array = [] # [{kind, id, delta}]
var _float_custom_seq: int = 0 # 自定义浮字入队序号（REV-L1，唯一 id 防合并）

const FLOAT_BLOCKED_SCENES: Array[String] = [
	"res://scenes/main.tscn",
	"res://scenes/echo_list.tscn",
	"res://scenes/stat_allocate.tscn",
]


func _ready() -> void:
	load_settings()
	apply_audio()
	apply_sfx_mute()
	apply_display()
	DialogueManager.dialogue_started.connect(func(_r: DialogueResource) -> void: dialogue_active = true)
	DialogueManager.dialogue_ended.connect(func(_r: DialogueResource) -> void: dialogue_active = false)
	DialogueManager.got_dialogue.connect(_on_got_dialogue)
	_build_float_layer()
	StatsSystem.stat_delta.connect(_on_stat_delta)
	RoundSystem.health_delta.connect(_on_health_delta)


func _process(_delta: float) -> void:
	# 场景切换即清空回看日志：回看范围是「当前场景内已播」。
	var current: Node = get_tree().current_scene
	if current != _log_scene:
		_log_scene = current
		dialogue_log.clear()
		_clear_floats()
		if current != null:
			# 热点标签底板化（FIX4a）：新场景根级 *Label 标签统一上
			# 底板（延迟一帧，等导演 _ready 的显隐口径先落定；显隐
			# 本身不在此处动）。枢纽场景的标签带 hotspot_plate 标记、
			# 由 round_hub 自行管理（含触发描边），此处跳过。
			_style_scene_hotspot_labels.call_deferred(current)


## 给场景根级热点标签上底板：直接子节点中名字以 Label 结尾的
## Label（早点摊/修车摊/巷口/病房等；黑板字 *Text、提示 *Hint
## 不在此列）。章节场景共用此口径，枢纽由 round_hub 自管。
func _style_scene_hotspot_labels(scene_root: Node) -> void:
	if not is_instance_valid(scene_root):
		return
	for child: Node in scene_root.get_children():
		if child is Label and child.name.ends_with("Label") \
				and not (child as Node).has_meta("hotspot_plate"):
			style_hotspot_label(child as Label, false)


## 记录一行已播对话。mutation 行文本为空，自动跳过；超长时丢最旧的。
func _on_got_dialogue(line: DialogueLine) -> void:
	var text: String = line.text.strip_edges()
	if text == "":
		return
	if line.character != "":
		dialogue_log.append("%s：%s" % [line.character, text])
	else:
		dialogue_log.append(text)
	while dialogue_log.size() > 200:
		dialogue_log.pop_front()


# --- 数值浮字通道（G1）---

func _build_float_layer() -> void:
	_float_layer = CanvasLayer.new()
	_float_layer.name = "FloatLayer"
	_float_layer.layer = 80 # 低于暂停层（90）、高于各场景 HUD
	_float_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_float_root = Control.new()
	_float_root.name = "FloatRoot"
	_float_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_float_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_float_layer.add_child(_float_root)
	add_child(_float_layer)


## 浮字文本定版格式：「<名> +N」/「<名> -N」，名走 StatsSystem 显示名。
func float_text_for(kind: String, stat_id: String, delta: int) -> String:
	var label: String = "健康" if kind == "health" else StatsSystem.display_name(stat_id)
	return "%s %s%d" % [label, "+" if delta > 0 else "-", absi(delta)]


func _on_stat_delta(stat_id: String, delta: int, _new_value: int) -> void:
	_record_float("stat", stat_id, delta)


func _on_health_delta(delta: int) -> void:
	_record_float("health", "health", delta)


func _record_float(kind: String, stat_id: String, delta: int) -> void:
	if delta == 0:
		return
	var text: String = float_text_for(kind, stat_id, delta)
	float_event_log.append({"kind": kind, "id": stat_id, "delta": delta, "text": text})
	while float_event_log.size() > 200:
		float_event_log.pop_front()
	if not _float_display_allowed():
		return
	_float_pending.append({"kind": kind, "id": stat_id, "delta": delta})
	_pump_float_queue()


func _float_display_allowed() -> bool:
	var current: Node = get_tree().current_scene
	if current == null:
		return false
	var path: String = current.scene_file_path
	if path in FLOAT_BLOCKED_SCENES:
		return false
	return path == "res://scenes/round_street.tscn" or path.begins_with("res://scenes/act")


func _pump_float_queue() -> void:
	while _float_active.size() < FLOAT_MAX_ACTIVE and not _float_pending.is_empty():
		# 排队合并：同 kind+id 的待播增量先合成净值再出字。
		var first: Dictionary = _float_pending.pop_front()
		var kind: String = String(first["kind"])
		var stat_id: String = String(first["id"])
		var net: int = int(first["delta"])
		if kind == "custom":
			# 自定义浮字（REV-L1）：文本自带、delta 恒 0，不走净值
			# 合并/归零跳过，按条目原文直接出字。
			_spawn_float(String(first.get("text", "")))
			continue
		var rest: Array = []
		for item: Dictionary in _float_pending:
			if String(item["kind"]) == kind and String(item["id"]) == stat_id:
				net += int(item["delta"])
			else:
				rest.append(item)
		_float_pending = rest
		if net == 0:
			continue
		_spawn_float(float_text_for(kind, stat_id, net))


func _spawn_float(text: String) -> void:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = COLOR_ACCENT
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", FONT_SMALL)
	label.add_theme_color_override("font_color", COLOR_TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	_float_root.add_child(panel)
	panel.reset_size()
	var view_w: float = get_viewport().get_visible_rect().size.x
	var slot: int = 0
	while slot < FLOAT_MAX_ACTIVE:
		var used: bool = false
		for entry: Dictionary in _float_active:
			if int(entry["slot"]) == slot:
				used = true
		if not used:
			break
		slot += 1
	# QA2-10：章节商店卡打开时（float_low_anchor）浮字改走屏幕下方
	# 中央——顶部中央正是商店卡的 ←返回 条，浮字压在其上沿看不清。
	var top_y: float = 516.0 if float_low_anchor else FLOAT_TOP_Y
	panel.position = Vector2((view_w - panel.size.x) * 0.5,
		top_y + float(slot) * FLOAT_ROW_H)
	_float_active.append({"node": panel, "slot": slot})
	float_shown.emit(text)
	var tween: Tween = panel.create_tween()
	tween.tween_property(panel, "position:y", panel.position.y - 24.0, FLOAT_DURATION)
	tween.parallel().tween_property(panel, "modulate:a", 0.0, FLOAT_DURATION)
	tween.tween_callback(func() -> void:
		for i in range(_float_active.size() - 1, -1, -1):
			if (_float_active[i] as Dictionary)["node"] == panel:
				_float_active.remove_at(i)
		panel.queue_free()
		_pump_float_queue())


## 自定义浮字（N1 零花钱用）：文本不走 stat_delta 的定版格式，由
## 调用方给全句（如「零花钱 +2」）；同样入 float_event_log 账
## （kind = "custom"），显示走同一浮字层与槽位纪律。
func push_float_text(text: String) -> void:
	if text == "":
		return
	float_event_log.append({"kind": "custom", "id": "", "delta": 0, "text": text})
	while float_event_log.size() > 200:
		float_event_log.pop_front()
	if not _float_display_allowed():
		return
	if _float_active.size() >= FLOAT_MAX_ACTIVE:
		# REV-L1：活跃槽满时不再静默丢弃——入待播队列（唯一 id 防
		# 泵的同键合并把两句不同的话并掉），槽空出后按原文补播。
		_float_custom_seq += 1
		_float_pending.append({"kind": "custom",
			"id": "custom_%d" % _float_custom_seq, "delta": 0,
			"text": text})
		return
	_spawn_float(text)


func clear_float_events() -> void:
	float_event_log.clear()


func _clear_floats() -> void:
	_float_pending.clear()
	for entry: Dictionary in _float_active:
		var panel: Node = entry["node"]
		if is_instance_valid(panel):
			panel.queue_free()
	_float_active.clear()


# --- 设置 ---

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	text_speed = clampf(float(cfg.get_value("settings", "text_speed", 1.0)), 0.25, 4.0)
	volume = clampf(float(cfg.get_value("settings", "volume", 0.8)), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("settings", "fullscreen", false))
	sfx_muted = bool(cfg.get_value("settings", "sfx_muted", false))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "text_speed", text_speed)
	cfg.set_value("settings", "volume", volume)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "sfx_muted", sfx_muted)
	cfg.save(SETTINGS_PATH)
	settings_changed.emit()


func set_text_speed(value: float) -> void:
	text_speed = clampf(value, 0.25, 4.0)
	save_settings()


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	apply_audio()
	save_settings()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	apply_display()
	save_settings()


func set_sfx_muted(value: bool) -> void:
	sfx_muted = value
	apply_sfx_mute()
	save_settings()


## 静音只落 SFX 总线：BGM 与氛围床照常（§6.2 口径——它关的是「手机
## 的声音」，不是游戏的声音）。
func apply_sfx_mute() -> void:
	var bus: int = AudioServer.get_bus_index("SFX")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, sfx_muted)


func apply_audio() -> void:
	var bus: int = AudioServer.get_bus_index("Master")
	if volume <= 0.001:
		AudioServer.set_bus_mute(bus, true)
	else:
		AudioServer.set_bus_mute(bus, false)
		AudioServer.set_bus_volume_db(bus, linear_to_db(volume))


func apply_display() -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED)


# --- 存档槽位元信息（标题/暂停共用口径，只读） ---

## 槽位结构化信息：exists / legacy / completed / run_count / saved_at /
## headline（一行摘要）。无档/损坏返回 {"exists": false}。
func slot_info(slot: int) -> Dictionary:
	var data: Dictionary = SaveSystem.read_save_data(slot)
	if data.is_empty():
		return {"exists": false}
	var legacy: bool = SaveSystem.is_legacy_data(data)
	var flags: Dictionary = data.get("flags", {})
	var completed: bool = bool(flags.get("game_completed", false))
	var headline: String
	if legacy:
		headline = "章节制时期的存档 · 第 %d 章" % SaveSystem.chapter_from_data(data)
	else:
		var period: int = int(data.get("period", 1))
		var period_name: String = String(RoundSystem.PERIOD_NAMES.get(period, ""))
		headline = "%s · 第 %d 回合" % [period_name, int(data.get("current_round", 1))]
	if completed:
		var ending_id: String = String(flags.get("ending_id", ""))
		if ending_id != "":
			headline += " · 已通关（结局 · %s）" % EndingSystem.ending_title(ending_id)
		else:
			headline += " · 已通关"
	var run_count: int = int(data.get("run_count", 1))
	if run_count > 1:
		headline += " · 第 %d 周目" % run_count
	return {
		"exists": true,
		"legacy": legacy,
		"completed": completed,
		"run_count": run_count,
		"saved_at": int(data.get("saved_at", 0)),
		"headline": headline,
	}


## 槽位一行文本（标题槽位面板与暂停存档面板共用）。
func slot_summary_text(slot: int) -> String:
	var info: Dictionary = slot_info(slot)
	if not bool(info.get("exists", false)):
		return "槽位 %d ·（空）" % (slot + 1)
	var text: String = "槽位 %d · %s" % [slot + 1, String(info["headline"])]
	var saved_at: int = int(info["saved_at"])
	if saved_at > 0:
		var dt: Dictionary = Time.get_datetime_dict_from_unix_time(saved_at)
		text += " · %04d-%02d-%02d %02d:%02d" % [
			int(dt["year"]), int(dt["month"]), int(dt["day"]),
			int(dt["hour"]), int(dt["minute"])]
	if bool(info["legacy"]):
		text += "（旧档按规矩保留，不可覆盖）"
	return text


# --- UI 规范样式助手（新 UI 共用，P5） ---

## 菜单题头底板（FIX6f U5）：与顶栏实底板同口径——底色取
## COLOR_PANEL（a=0.98，与 TopBar sub_resource 逐值一致）、1px
## 灰绿边、圆角 6、内边距 16/6。由 round_hub 的
## _style_menu_title 给题头 Label 作 normal 样式盒套用，字号/
## 对齐不变。
static func title_plate_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = Color(0.35, 0.42, 0.39, 1)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


## 互动提示文案（FIX6f U6）：触屏设备（点按即互动）显示「点按
## 互动」、键鼠显示「按 E 互动」——回合枢纽 _process 与六个章节
## 导演 _ready 共用此入口。touch_override 供测试双端断言与无障碍
## 覆盖：-1 自动（DisplayServer 判定）/ 0 键鼠 / 1 触屏。
static var touch_prompt_override: int = -1


static func interact_prompt_text() -> String:
	var touch: bool = DisplayServer.is_touchscreen_available()
	if touch_prompt_override >= 0:
		touch = touch_prompt_override == 1
	return "点按互动" if touch else "按 E 互动"


## 面板样式：深底 + 搪瓷蓝细边 + 圆角。
static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = COLOR_ACCENT
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	return style


## 按钮四态（常态/悬停/按下/禁用）按规范统一上色。
static func style_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.16, 0.21, 0.19, 1)
	normal.border_color = Color(0.35, 0.42, 0.39, 1)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	var hover := normal.duplicate() as StyleBoxFlat
	hover.border_color = COLOR_ACCENT_LIGHT
	hover.border_width_left = 2
	hover.border_width_top = 2
	hover.border_width_right = 2
	hover.border_width_bottom = 2
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = COLOR_ACCENT
	pressed.border_color = COLOR_ACCENT_LIGHT
	# 禁用态与可点态双通道拉开（FIX4a）：底板明显变暗 + 字色再压
	# 一档透明度——治「灰着的按钮看不清是禁用还是可点」。
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.08, 0.10, 0.09, 1)
	disabled.border_color = Color(0.20, 0.23, 0.21, 1)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", COLOR_TEXT)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.50, 0.55, 0.52, 0.45))
	btn.add_theme_font_size_override("font_size", FONT_BODY)


## 统一返回键（FIX4a，设计 §1.4）：文案恒「← 返回」、尺寸
## ≥104×52、GameUI 按钮样式。位置（面板左上角）由各面板在场景
## 里把本键排在容器首位保证，本函数只管长相与尺寸。
static func style_back_button(btn: Button) -> void:
	style_button(btn)
	btn.text = BACK_TEXT
	btn.custom_minimum_size = SIZE_BACK_MIN


## 结局分页呈现（REV-L8）：回合枢纽与第六章导演的 _show_ending_page
## 头部（正文/按钮文案/token 自增）原逐字相同，抽为共用静态——
## 喂入各自的正文标签/按钮/页表/当前页/token，返回自增后的
## token 供调用方回写；E-F 尾页停顿的尾巴仍留在各导演内。
static func show_ending_page(body: Label, next_button: Button,
		pages: Array, page: int, token: int) -> int:
	body.text = String(pages[page])
	var is_last: bool = page >= pages.size() - 1
	next_button.text = "看回响清单" if is_last else "下一页"
	return token + 1


## 章节场景地点标签显隐（QA2-08/09）：模态卡（章节卡/时段卡/商店
## 卡/结局卡/手机）打开时隐藏场景根级地点标签——标签无衬底整屏
## 散布，卡面打开后在卡边透出、与卡面文字打架（回合枢纽 FIX6f
## 同口径）。BlackboardText（黑板粉笔字）与 StageHint（导演提示）
## 是场景内容而非地点标签，不动。各章节导演在 _process 调用。
static func refresh_chapter_spot_labels(scene_root: Node, modal_open: bool) -> void:
	for child: Node in scene_root.get_children():
		if child is Label and String(child.name) not in ["BlackboardText", "StageHint"]:
			(child as Label).visible = not modal_open


## 热点标签底板（FIX4a，设计 §1.3）：深色底板 + 左侧 4 px 搪瓷蓝
## 竖条 + 白字，与对话框名牌同一视觉语言；底板高 ≥40、字号 18、
## 左右内边距 ≥14。highlighted 时整圈描边换搪瓷蓝亮色——只给
## 当前回合触发事件关联的那一处热点（枢纽管理），不做闪烁。
## 位置口径：保持标签原中心点，只改尺寸（底板即标签本体）。
static func style_hotspot_label(label: Label, highlighted: bool) -> void:
	var center: Vector2 = label.position + label.size * 0.5
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = COLOR_ACCENT_LIGHT if highlighted else Color(0.35, 0.42, 0.39, 1)
	style.set_border_width_all(2 if highlighted else 1)
	style.border_width_left = 4
	if highlighted:
		style.border_color = COLOR_ACCENT_LIGHT
	style.set_corner_radius_all(4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	label.add_theme_stylebox_override("normal", style)
	label.add_theme_color_override("font_color", COLOR_TEXT)
	label.add_theme_font_size_override("font_size", 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.reset_size()
	label.position = center - label.size * 0.5
	# QA2-13：整牌钳进视口（留 4px 边）——贴边热点（如城里健身房，
	# 中心 x=90）底板展开后左半出屏、首字被裁；只平移不改尺寸。
	var view_size: Vector2 = label.get_viewport().get_visible_rect().size
	label.position.x = clampf(label.position.x, 4.0,
		maxf(4.0, view_size.x - label.size.x - 4.0))
	label.position.y = clampf(label.position.y, 4.0,
		maxf(4.0, view_size.y - label.size.y - 4.0))
