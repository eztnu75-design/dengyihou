extends Control
## 标题画面（R1 起主入口切换为回合制；章节制降级为次要入口，迁移期共存）。
##
## 主入口路由（回合制，底本：回合制改造方案第四/七节）：
## - 无存档：「开始」→ start_new_game(false) → 属性分配 → 回合街景·回合 1；
##   「继续」置灰。
## - v3 存档未通关：「开始」与「继续」都读最近存档进回合街景——恢复口径为
##   回到回合开始（回合结束才落盘，体力与地区恢复为存档时的回合开始值；
##   体力上限随成长可达 260，不再恒为 100——REV-L5 注释订正）。
## - v3 存档已通关：「继续」读档进回合街景（末回合状态）；「开始」新开
##   一周目；「回响清单」入口出现（读档后进清单页）；「继承属性 ·
##   二周目」入口出现（R5：读档恢复属性与周目 → start_new_game(true)
##   → 分配 → 回合 1 重走，语义与 legacy 继承入口一致）。
## - Legacy 存档（版本 <3，方案第七节写死）：「继续」置灰，状态行提示
##   「这是章节制时期的存档，回合制需新开一周目」；已通关的另有
##   「回响清单」（load_legacy_for_view 只读回看）与「继承属性 · 二周目」
##   （begin_legacy_ngplus → 分配 → 回合 1）两个入口；旧档不删不覆盖。
##
## 次要入口「旧版章节制」：保留 S2–S8 的章节路由——有章节进度则读档按
## 章节入口（SaveSystem.current_chapter）进对应街景（legacy 章节档走
## load_legacy_for_view + chapter_from_data 补入口）；无存档则新开
## 章节制一周目（分配时 next_after_allocate = "chapter"）。
## 两种入口各自续档：回合档与章节档同为 v3 格式，但回合字段/章节入口
## 互不驱动，勿混用入口续同一周目（README 回合制框架节）。

const ALLOCATE_SCENE: String = "res://scenes/stat_allocate.tscn"
const ECHO_LIST_SCENE: String = "res://scenes/echo_list.tscn"
const ROUND_SCENE: String = "res://scenes/round_street.tscn"
const STREET_SCENE: String = "res://scenes/act1_street.tscn"
const STREET2_SCENE: String = "res://scenes/act2_street.tscn"
const STREET3_SCENE: String = "res://scenes/act3_street.tscn"
const HOSPITAL_SCENE: String = "res://scenes/act4_hospital.tscn"
const STREET5_SCENE: String = "res://scenes/act5_street.tscn"
const STREET6_SCENE: String = "res://scenes/act6_street.tscn"
const DEFAULT_STATUS: String = "操作：A/D 或 ←/→ 走动，E 互动"
const TOUCH_STATUS: String = "点按地面走动，点按摊位与人物互动"
const LEGACY_STATUS: String = "这是章节制时期的存档，回合制需新开一周目（旧档保留，不会删除）"

## _ready 时定的最近存档槽位与分类；-1 = 无存档。
var _continue_slot: int = -1
var _save_kind: String = "none" # none / v3 / legacy
var _save_completed: bool = false

@onready var continue_button: Button = %ContinueButton
@onready var echo_button: Button = %EchoButton
@onready var legacy_ng_button: Button = %LegacyNgButton
@onready var ng_button: Button = %NgPlusButton
@onready var status_label: Label = %StatusLabel
@onready var slots_overlay: Control = %SlotsOverlay
@onready var slots_rows_box: VBoxContainer = %TitleSlotRows
@onready var slots_status: Label = %SlotsStatus

## 槽位面板行（P5）：[{label, load_button, delete_button}]，下标 = 槽位。
var _slot_rows: Array = []
## 删档两步确认的待确认槽位（-1 = 无）。
var _delete_armed_slot: int = -1


## 操作提示按平台分流：触屏设备（安卓/带触屏）给点按口径，
## 其余给键鼠口径（与 player.gd 点按走动的实际接线一致）。
func _default_status() -> String:
	if OS.has_feature("android") or OS.has_feature("ios") \
			or DisplayServer.is_touchscreen_available():
		return TOUCH_STATUS
	return DEFAULT_STATUS


func _ready() -> void:
	# BGM 自标题画面起播（P8，设计第二节）；环境床在标题淡出。
	AudioDirector.to_title()
	# 主按钮统一 GameUI 规范样式（尺寸在 tscn 里统一 380x54）。
	for btn_name: String in ["StartButton", "ContinueButton", "SlotsButton",
			"EchoButton", "LegacyNgButton", "NgPlusButton", "OldEntryButton",
			"QuitButton"]:
		GameUI.style_button(get_node("%" + btn_name) as Button)
	_refresh_save_state()
	%StartButton.pressed.connect(_on_start_pressed)
	%ContinueButton.pressed.connect(_on_continue_pressed)
	%QuitButton.pressed.connect(_on_quit_pressed)
	%OldEntryButton.pressed.connect(_on_old_entry_pressed)
	echo_button.pressed.connect(_on_echo_pressed)
	legacy_ng_button.pressed.connect(_on_legacy_ng_pressed)
	ng_button.pressed.connect(_on_ng_pressed)
	# 存档槽位面板（P5）：三槽元信息与 GameUI/暂停菜单同一口径。
	%SlotsButton.pressed.connect(_on_slots_pressed)
	%SlotsCloseButton.pressed.connect(func() -> void: slots_overlay.visible = false)
	(%SlotsPanel as PanelContainer).add_theme_stylebox_override("panel", GameUI.panel_style())
	# 槽位面板关闭键走统一返回键口径（FIX4a）：文案「← 返回」+
	# ≥104×52，tscn 里已排到面板首位。
	GameUI.style_back_button(%SlotsCloseButton)
	_build_slot_rows()


## 标题主按钮状态随最近存档刷新（_ready 与删档后共用）。
func _refresh_save_state() -> void:
	_continue_slot = SaveSystem.latest_save_slot()
	_save_kind = "none"
	_save_completed = false
	if _continue_slot >= 0:
		var data: Dictionary = SaveSystem.read_save_data(_continue_slot)
		_save_kind = "legacy" if SaveSystem.is_legacy_data(data) else "v3"
		var flags: Dictionary = data.get("flags", {})
		_save_completed = bool(flags.get("game_completed", false))
	# 「继续」只对 v3 档可用；legacy 档按方案置灰并给提示。
	continue_button.disabled = _save_kind != "v3"
	status_label.text = LEGACY_STATUS if _save_kind == "legacy" else _default_status()
	# QA2-21：有未通关 v3 档时「开始游戏」实为接着存档进回合制
	# （_on_start_pressed 口径），原先零提示——玩家会以为开了新局
	# 却带着旧属性/回响。把话写在明面上：状态行补一行说明，开始
	# 按钮文案同步改成「接着存档」。
	var start_btn: Button = get_node("%StartButton") as Button
	if _save_kind == "v3" and not _save_completed:
		status_label.text += "\n有未完成的存档：「开始游戏」将接着这份存档进入回合制，属性与回响沿用存档；想全新开始，先在「存档槽位」里删掉它。"
		start_btn.text = "开始游戏（接着存档）"
	else:
		start_btn.text = "开始游戏"
	# 回响清单回看入口：最近存档已通关时出现（v3 与 legacy 通关档都可回看）。
	echo_button.visible = _save_completed
	# Legacy 通关档的继承入口：仅 legacy + 已通关时出现。
	legacy_ng_button.visible = _save_kind == "legacy" and _save_completed
	# v3 通关档的继承入口（R5）：仅 v3 + 已通关时出现。
	ng_button.visible = _save_kind == "v3" and _save_completed


# --- 存档槽位面板（P5） ---

func _build_slot_rows() -> void:
	for slot: int in SaveSystem.SLOT_COUNT:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", GameUI.FONT_SMALL)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var load_button := Button.new()
		load_button.text = "读取"
		GameUI.style_button(load_button)
		load_button.custom_minimum_size = Vector2(0, GameUI.SIZE_ROW_H)
		load_button.add_theme_font_size_override("font_size", GameUI.FONT_SMALL)
		load_button.pressed.connect(_on_slot_load.bind(slot))
		var delete_button := Button.new()
		delete_button.text = "删除"
		GameUI.style_button(delete_button)
		delete_button.custom_minimum_size = Vector2(0, GameUI.SIZE_ROW_H)
		delete_button.add_theme_font_size_override("font_size", GameUI.FONT_SMALL)
		delete_button.pressed.connect(_on_slot_delete.bind(slot))
		row.add_child(label)
		row.add_child(load_button)
		row.add_child(delete_button)
		slots_rows_box.add_child(row)
		_slot_rows.append({"label": label, "load": load_button, "delete": delete_button})


func _on_slots_pressed() -> void:
	_delete_armed_slot = -1
	slots_status.text = ""
	_refresh_slot_rows()
	slots_overlay.visible = true


func _refresh_slot_rows() -> void:
	for slot: int in SaveSystem.SLOT_COUNT:
		var row: Dictionary = _slot_rows[slot]
		(row["label"] as Label).text = GameUI.slot_summary_text(slot)
		var info: Dictionary = GameUI.slot_info(slot)
		var exists: bool = bool(info.get("exists", false))
		var legacy: bool = bool(info.get("legacy", false))
		# 读取只对 v3 档开放（legacy 走回看/继承入口）；删除对空槽与
		# legacy 档禁用（旧档按规矩保留，不提供删档入口）。
		(row["load"] as Button).disabled = not exists or legacy
		(row["delete"] as Button).disabled = not exists or legacy
		(row["delete"] as Button).text = "确认删除？" if _delete_armed_slot == slot else "删除"


func _on_slot_load(slot: int) -> void:
	if not SaveSystem.load_game(slot):
		slots_status.text = "槽位 %d 读取失败（文件缺失或损坏）。" % (slot + 1)
		return
	get_tree().change_scene_to_file(ROUND_SCENE)


func _on_slot_delete(slot: int) -> void:
	if _delete_armed_slot != slot:
		_delete_armed_slot = slot
		slots_status.text = "再点一次「确认删除？」才会删掉槽位 %d，删了就没了。" % (slot + 1)
		_refresh_slot_rows()
		return
	_delete_armed_slot = -1
	if SaveSystem.delete_save(slot):
		slots_status.text = "槽位 %d 已删除。" % (slot + 1)
	else:
		slots_status.text = "槽位 %d 删除失败。" % (slot + 1)
	_refresh_slot_rows()
	_refresh_save_state()


## 回看回响清单：v3 走正常读档；legacy 走只读回看（不应用回合/章节状态）。
func _on_echo_pressed() -> void:
	if _continue_slot < 0:
		return
	var ok: bool
	if _save_kind == "legacy":
		ok = SaveSystem.load_legacy_for_view(_continue_slot)
	else:
		ok = SaveSystem.load_game(_continue_slot)
	if not ok:
		status_label.text = "存档读取失败（文件缺失或损坏）"
		return
	get_tree().change_scene_to_file(ECHO_LIST_SCENE)


## v3 通关档继承属性开 NG+（R5）：先正常读档恢复属性与周目，再按
## start_new_game(keep_stats = true) 语义开新周目（旗标清空、回合复位、
## 属性全额继承）→ 分配 → 回合 1。分配池口径与 legacy 继承一致（继承值
## 占池，既有占位行为，见 stat_allocate.gd）。
func _on_ng_pressed() -> void:
	if _continue_slot < 0 or not SaveSystem.load_game(_continue_slot):
		status_label.text = "存档读取失败（文件缺失或损坏）"
		return
	SaveSystem.start_new_game(true)
	SaveSystem.next_after_allocate = "round"
	get_tree().change_scene_to_file(ALLOCATE_SCENE)


## Legacy 通关档继承属性开 NG+（回合制）：继承属性与周目 → 分配 → 回合 1。
func _on_legacy_ng_pressed() -> void:
	if _continue_slot < 0 or not SaveSystem.begin_legacy_ngplus(_continue_slot):
		status_label.text = "继承失败（仅章节制时期的通关存档可继承）"
		return
	SaveSystem.next_after_allocate = "round"
	get_tree().change_scene_to_file(ALLOCATE_SCENE)


## 读最近 v3 存档并进回合街景（回到回合开始）；成功返回 true。
func _load_latest_and_enter_round() -> bool:
	if _continue_slot < 0 or not SaveSystem.load_game(_continue_slot):
		status_label.text = "存档读取失败（文件缺失或损坏）"
		return false
	get_tree().change_scene_to_file(ROUND_SCENE)
	return true


## 新开回合制一周目：不继承属性 → 分配（去向 = 回合街景）→ 回合 1。
func _start_round_new_game() -> void:
	SaveSystem.start_new_game(false)
	SaveSystem.next_after_allocate = "round"
	get_tree().change_scene_to_file(ALLOCATE_SCENE)


func _on_start_pressed() -> void:
	# v3 未通关存档在场时，「开始」也接着进度走（与旧标题口径一致）。
	if _save_kind == "v3" and not _save_completed:
		_load_latest_and_enter_round()
		return
	_start_round_new_game()


func _on_continue_pressed() -> void:
	if _save_kind == "v3":
		_load_latest_and_enter_round()


# --- 次要入口：旧版章节制（S2–S8 路由保留） ---

## 按章节入口决定进哪一章的街景（章节制原口径，入口上限 6）。
func _chapter_scene_for(chapter: int) -> String:
	if chapter >= 6:
		return STREET6_SCENE
	if chapter >= 5:
		return STREET5_SCENE
	if chapter >= 4:
		return HOSPITAL_SCENE
	if chapter >= 3:
		return STREET3_SCENE
	if chapter >= 2:
		return STREET2_SCENE
	return STREET_SCENE


func _on_old_entry_pressed() -> void:
	if _continue_slot >= 0:
		var data: Dictionary = SaveSystem.read_save_data(_continue_slot)
		if _save_kind == "legacy":
			# Legacy 章节档：只读应用全局状态，再按完成标记补章节入口。
			if not SaveSystem.load_legacy_for_view(_continue_slot):
				status_label.text = "存档读取失败（文件缺失或损坏）"
				return
			SaveSystem.current_chapter = SaveSystem.chapter_from_data(data)
		elif not SaveSystem.load_game(_continue_slot):
			status_label.text = "存档读取失败（文件缺失或损坏）"
			return
		get_tree().change_scene_to_file(_chapter_scene_for(SaveSystem.current_chapter))
		return
	# 无存档：新开章节制一周目（分配去向 = 第一章）。
	SaveSystem.start_new_game(false)
	SaveSystem.next_after_allocate = "chapter"
	get_tree().change_scene_to_file(ALLOCATE_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
