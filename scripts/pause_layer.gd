extends CanvasLayer
## 暂停层 —— autoload 名 PauseLayer（P5）。回合枢纽与章节场景共用
## 一套：Esc 呼出（继续 / 存档 / 对话回看 / 设置 / 回标题），打开时
## get_tree().paused = true 真暂停；本层 process_mode = Always，
## 暂停中仍可交互。
##
## 守卫口径（与 QA1 的 dialogue_active 守卫一致）：对话进行中 Esc
## 不呼出暂停（Esc 归气球跳过打字）；标题 / 回响清单 / 属性分配
## 场景不呼出。对话回看（L 键或菜单进入）只读 GameUI 的本场景
## 已播日志，不剧透未播内容。
##
## 「已保存」提示：接 SaveSystem.save_completed——手动存档与回合
## 自动存档成功都走这个信号，右上角小字淡入淡出约 2 秒；提示层
## mouse_filter 全程忽略，不挡操作、不打断演出。

const TITLE_SCENE: String = "res://scenes/main.tscn"
## 不呼出暂停的场景（标题自有存档槽位面板；清单/分配是流程页）。
const BLOCKED_SCENES: Array[String] = [
	"res://scenes/main.tscn",
	"res://scenes/echo_list.tscn",
	"res://scenes/stat_allocate.tscn",
]

var is_open: bool = false
var _panel: String = "main" # main / slots / settings / log
## 属性回看行（G1，成长设计稿 §6.1）：主面板内代码构建，与顶栏/
## 记事本同源同值（七维 + 体力/健康双值），只读呈现。
var _stats_label: Label = null
var _log_standalone: bool = false
var _slot_rows: Array = [] # [{label: Label, button: Button}]
var _toast_tween: Tween = null

@onready var ui_root: Control = %UI
@onready var main_panel: PanelContainer = %MainPanel
@onready var slots_panel: PanelContainer = %SlotsPanel
@onready var settings_panel: PanelContainer = %SettingsPanel
@onready var log_panel: PanelContainer = %LogPanel
@onready var slot_rows_box: VBoxContainer = %SlotRows
@onready var slots_status: Label = %SlotsStatus
@onready var log_label: Label = %LogLabel
@onready var volume_slider: HSlider = %VolumeSlider
@onready var fullscreen_check: CheckBox = %FullscreenCheck
@onready var speed_slow: Button = %SpeedSlow
@onready var speed_normal: Button = %SpeedNormal
@onready var speed_fast: Button = %SpeedFast
@onready var toast_panel: PanelContainer = %ToastPanel
@onready var menu_button: Button = %MenuButton


func _ready() -> void:
	ui_root.visible = false
	toast_panel.visible = false
	# 安卓触控入口：手机上没有 Esc / L 键，用屏幕「菜单」按钮呼出
	# 本菜单（回看入口在菜单内，不另设键）。样式走 GameUI 规范，
	# 行为走与 Esc 完全相同的 open()/close()/can_open() 口径。
	menu_button.visible = false
	GameUI.style_button(menu_button)
	menu_button.pressed.connect(_on_menu_button_pressed)
	for panel: PanelContainer in [main_panel, slots_panel, settings_panel, log_panel, toast_panel]:
		panel.add_theme_stylebox_override("panel", GameUI.panel_style())
	for btn_name: String in ["ResumeButton", "SaveButton", "LogButton", "SettingsButton",
			"QuitToTitleButton"]:
		var main_btn: Button = get_node("%" + btn_name) as Button
		GameUI.style_button(main_btn)
		# 次级按钮行高 ≥52（FIX4a 尺寸规范）。
		main_btn.custom_minimum_size = Vector2(280, GameUI.SIZE_ROW_H)
	# 子面板统一返回键（FIX4a）：文案/尺寸走 style_back_button，
	# tscn 里已排到各子面板首位；此处再左对齐收口（面板左上角）。
	for btn_name: String in ["SlotsBackButton", "SettingsBackButton", "LogCloseButton"]:
		var back_btn: Button = get_node("%" + btn_name) as Button
		GameUI.style_back_button(back_btn)
		back_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# 属性回看行：插在标题与按钮之间（代码构建，不动 tscn 既有结构）。
	_stats_label = Label.new()
	_stats_label.name = "PauseStatsLabel"
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.add_theme_font_size_override("font_size", GameUI.FONT_SMALL)
	_stats_label.add_theme_color_override("font_color", GameUI.COLOR_TEXT)
	var main_vbox: VBoxContainer = main_panel.get_node("MainVBox") as VBoxContainer
	main_vbox.add_child(_stats_label)
	main_vbox.move_child(_stats_label, 1)
	(%ResumeButton as Button).pressed.connect(close)
	(%SaveButton as Button).pressed.connect(func() -> void: show_panel("slots"))
	(%LogButton as Button).pressed.connect(func() -> void: show_panel("log"))
	(%SettingsButton as Button).pressed.connect(func() -> void: show_panel("settings"))
	(%QuitToTitleButton as Button).pressed.connect(_on_quit_to_title)
	(%SlotsBackButton as Button).pressed.connect(func() -> void: show_panel("main"))
	(%SettingsBackButton as Button).pressed.connect(func() -> void: show_panel("main"))
	(%LogCloseButton as Button).pressed.connect(_on_log_close)
	# 存档槽位行（代码构建，与标题面板同一 GameUI 口径）。
	for slot: int in SaveSystem.SLOT_COUNT:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", GameUI.FONT_SMALL)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var button := Button.new()
		button.text = "保存到此槽"
		GameUI.style_button(button)
		button.custom_minimum_size = Vector2(0, GameUI.SIZE_ROW_H)
		button.add_theme_font_size_override("font_size", GameUI.FONT_SMALL)
		button.pressed.connect(_on_slot_save.bind(slot))
		row.add_child(label)
		row.add_child(button)
		slot_rows_box.add_child(row)
		_slot_rows.append({"label": label, "button": button})
	# 设置控件接线。
	var group := ButtonGroup.new()
	for pair: Array in [[speed_slow, 0.5], [speed_normal, 1.0], [speed_fast, 2.0]]:
		var btn: Button = pair[0]
		btn.toggle_mode = true
		btn.button_group = group
		GameUI.style_button(btn)
		btn.add_theme_font_size_override("font_size", GameUI.FONT_SMALL)
		btn.pressed.connect(func() -> void: GameUI.set_text_speed(float(pair[1])))
	volume_slider.value_changed.connect(func(value: float) -> void:
		GameUI.volume = value / 100.0
		GameUI.apply_audio())
	volume_slider.drag_ended.connect(func(_changed: bool) -> void: GameUI.save_settings())
	fullscreen_check.toggled.connect(func(on: bool) -> void: GameUI.set_fullscreen(on))
	# 存档成功统一反馈（手动 + 自动同一信号，QA1 的 autosave 也走它）。
	SaveSystem.save_completed.connect(func(_slot: int) -> void: show_save_toast())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_menu"):
		if is_open:
			if _panel != "main":
				if _panel == "log" and _log_standalone:
					close()
				else:
					show_panel("main")
			else:
				close()
			get_viewport().set_input_as_handled()
		elif can_open():
			open()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dialogue_log"):
		if not is_open and can_open():
			open()
			# 必须在 open() 之后置位：open() 会把 _log_standalone 复位为
			# false（暂停菜单入口口径），先置位会被冲掉，Esc 就关不掉
			# 独立回看（P5 单跑 P5C-log-closed 实测抓到）。
			_log_standalone = true
			show_panel("log")
			get_viewport().set_input_as_handled()


## 安卓系统返回键（安卓核查中-1）：project.godot 已置
## quit_on_go_back=false，返回键不再直接退应用，改走本通知——与
## 屏幕「菜单」按钮同一口径：暂停开着 → 关暂停；游戏中 → 开暂停；
## 标题 / 回响清单 / 属性分配等流程页与对话中 can_open() 为假，不
## 处理（停留在原地，绝不退出）。桌面 Esc 路径不受影响。
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_go_back()


func handle_go_back() -> void:
	if is_open:
		close()
	elif can_open():
		open()


func _process(_delta: float) -> void:
	# 「菜单」按钮可见口径与呼出守卫一致：游戏进行中（非流程页、
	# 非对话中）才显示；暂停打开后隐藏（菜单本身即出口）。
	# 本层 process_mode = Always，暂停中本函数照常运行。
	menu_button.visible = not is_open and not GameUI.dialogue_active \
		and _in_game_scene()


## 当前节点是否处于可呼出暂停的游戏场景（与 can_open 的场景口径相同，
## 但不含对话判定，供按钮可见性单独使用）。
func _in_game_scene() -> bool:
	var current: Node = get_tree().current_scene
	return current != null and current.scene_file_path not in BLOCKED_SCENES


## 触控「菜单」按钮：与 Esc 同一入口——已打开则关闭，未打开且
## 守卫放行才呼出；对话中 can_open() 为假，按下无动作（与 Esc 一致）。
func _on_menu_button_pressed() -> void:
	if is_open:
		close()
	elif can_open():
		open()


## 当前场景是否允许呼出暂停：对话中、流程页场景、场景切换中均拒绝。
func can_open() -> bool:
	if GameUI.dialogue_active:
		return false
	var current: Node = get_tree().current_scene
	if current == null:
		return false
	return current.scene_file_path not in BLOCKED_SCENES


func open() -> void:
	is_open = true
	_log_standalone = false
	ui_root.visible = true
	show_panel("main")
	get_tree().paused = true


func close() -> void:
	is_open = false
	ui_root.visible = false
	get_tree().paused = false


## 属性回看行文本：七维与 StatsSystem 逐值一致 + 体力/健康双值。
## 体力分母 G2 起改指 stamina_max；体力行下加成长三段进度
## （§9.2-4），只读 stamina_max 与阶段盖常量，不存第二份账。
func stats_summary_text() -> String:
	var parts: Array[String] = []
	for stat_id: String in StatsSystem.ALL_STAT_IDS:
		# 门槛邻近小点（G4 §9.2-5）：与顶栏同一处口径
		# （StatsSystem.gate_dot_suffix），两面同点不同步即穿帮。
		parts.append("%s %d%s" % [StatsSystem.display_name(stat_id),
			StatsSystem.get_stat(stat_id),
			StatsSystem.gate_dot_suffix(stat_id)])
	return "%s\n体力 %d/%d · 健康 %d/%d\n%s" % [" · ".join(parts),
		RoundSystem.stamina, RoundSystem.stamina_max,
		RoundSystem.health, RoundSystem.MAX_HEALTH,
		stamina_progress_text()]


## 体力成长三段进度（G2 §9.2-4）：三期各四格——已过段按值满格、
## 当前段按（现值 − 期初值）/（阶段盖 − 期初值）比例、未到段空格；
## 比例纯由 stamina_max 对 [100→140→180→260] 三段区间的位置决
## 定（不读 period），四定版点 100/140/180/260 逐格可构造核对。
func stamina_progress_text() -> String:
	var starts: Array[int] = [100, 140, 180]
	var caps: Array[int] = [140, 180, 260]
	var names: Array[String] = ["高三", "暑假", "毕业后"]
	var cur: int = RoundSystem.stamina_max
	var segs: Array[String] = []
	for i in 3:
		var filled: int = 0
		if cur >= caps[i]:
			filled = 4
		elif cur > starts[i]:
			filled = int(round(4.0 * float(cur - starts[i]) \
				/ float(caps[i] - starts[i])))
		segs.append("%s %s" % [names[i],
			"▓".repeat(filled) + "░".repeat(4 - filled)])
	return "体力成长：%s（全程上限 %d）" % [" · ".join(segs),
		RoundSystem.STAMINA_MAX_CAP]


func show_panel(panel: String) -> void:
	_panel = panel
	if panel == "main" and _stats_label != null:
		_stats_label.text = stats_summary_text()
	main_panel.visible = panel == "main"
	slots_panel.visible = panel == "slots"
	settings_panel.visible = panel == "settings"
	log_panel.visible = panel == "log"
	if panel == "slots":
		_refresh_slots()
		slots_status.text = ""
	elif panel == "settings":
		_refresh_settings()
	elif panel == "log":
		_refresh_log()


func _on_log_close() -> void:
	if _log_standalone:
		close()
	else:
		show_panel("main")


func _on_quit_to_title() -> void:
	close()
	get_tree().change_scene_to_file(TITLE_SCENE)


# --- 存档面板 ---

func _refresh_slots() -> void:
	for slot: int in SaveSystem.SLOT_COUNT:
		var row: Dictionary = _slot_rows[slot]
		(row["label"] as Label).text = GameUI.slot_summary_text(slot)
		var info: Dictionary = GameUI.slot_info(slot)
		# legacy 槽按规矩不可覆盖：按钮置灰（save_game 本身也会拒绝）。
		(row["button"] as Button).disabled = bool(info.get("legacy", false))


func _on_slot_save(slot: int) -> void:
	if SaveSystem.save_game(slot):
		slots_status.text = "已保存到槽位 %d。" % (slot + 1)
	else:
		slots_status.text = "没存上：%s" % _save_fail_reason()
	_refresh_slots()


func _save_fail_reason() -> String:
	match SaveSystem.last_save_status:
		SaveSystem.SAVE_LEGACY_SLOT:
			return "这个槽位是章节制时期的旧存档，按规矩不覆盖。"
		SaveSystem.SAVE_INVALID_SLOT:
			return "槽位不对。"
		_:
			return "写入失败。"


# --- 设置面板 ---

func _refresh_settings() -> void:
	speed_slow.button_pressed = is_equal_approx(GameUI.text_speed, 0.5)
	speed_normal.button_pressed = is_equal_approx(GameUI.text_speed, 1.0)
	speed_fast.button_pressed = is_equal_approx(GameUI.text_speed, 2.0)
	volume_slider.set_value_no_signal(GameUI.volume * 100.0)
	fullscreen_check.set_pressed_no_signal(GameUI.fullscreen)


# --- 对话回看 ---

func _refresh_log() -> void:
	if GameUI.dialogue_log.is_empty():
		log_label.text = "（这个场景里还没说过话。）"
	else:
		log_label.text = "\n".join(GameUI.dialogue_log)


# --- 已保存提示 ---

## 右上角「已保存」小字：淡入后停留约 1.6 秒再淡出，全程约 2 秒。
func show_save_toast() -> void:
	toast_panel.visible = true
	toast_panel.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(func() -> void: toast_panel.visible = false)
