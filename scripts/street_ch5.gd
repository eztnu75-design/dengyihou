extends Node2D
## 第五章「夏天」街景枢纽导演（与前章同一条街，盛夏强光：背景精灵带夏日亮调）。
##
## 本章跨三场景：街景（枢纽）/ 车站（scripts/street_ch5_station.gd）/
## 医院（scripts/street_ch5_hospital.gd），跨场景进度全靠 StoryState 旗标，
## 本导演每次进入街景时按旗标恢复阶段（与存档 current_chapter 路由同口径：
## 只恢复全局状态，从当前阶段继续）。
##
## 流程：章节标题卡「第五章 · 夏天」→ 录取（自动）→ 打工买手机（自动，
## 解锁手机界面）→ 自由时段（手机里与青梅的聊天推进：秒回→隔日→打字-删除
## → 她通知明天上午走）→ 时段卡「那天上午」→ 老周关摊（对撞同日镜像）→
## 对撞选择（走位即选择：先去车站 ch5_farewell / 先去医院 ch5_hospital）→
## 另一边晚到弱化版 → 巷口黑板留字 → 收拾行李（杯子）→ 章末卡 → 回标题。
## 节拍底本：故事线总纲第五章 + 分支与因果设计 v1/v1.1 + 购物与手机设计 v1，
## 对话在 dialogue/chapter5.dialogue，聊天在 scripts/phone_ui.gd。
##
## 章末会调一次 SaveSystem.save_game(0) 落盘 ch5_done 与全部第五章旗标，
## 章节入口推进到 6。

const DIALOGUE_PATH: String = "res://dialogue/chapter5.dialogue"
const TITLE_SCENE: String = "res://scenes/main.tscn"
const STATION_SCENE: String = "res://scenes/act5_station.tscn"
const HOSPITAL_SCENE: String = "res://scenes/act5_hospital.tscn"
const CHAPTER_CARD_SECONDS: float = 2.0
const BLACKBOARD_TEXT: String = "好好读书"

const HEARSAY_STATION_FIRST: String = "（医院那边，复查已经做完了。母亲坐在长椅上，说：没事。）"
const HOOK_STATION_FIRST: String = "车开出很远了，他还站在站台上。"
const HEARSAY_HOSPITAL_FIRST: String = "（车站那边，他到底没赶上。她在黑板上，给孩子们留了字。）"
const HOOK_HOSPITAL_FIRST: String = "医院走廊的长椅，坐了一会儿，就凉了。"

enum Stage { ADMIT, BUY, FREE, ZHOU, CHOICE, LATE, BOARD, LUGGAGE, DONE }

var stage: int = Stage.ADMIT
var chapter_finished: bool = false
var intro_done: bool = false
var dialogue_active: bool = false
var current_balloon: CanvasLayer = null
var dialogue_resource: DialogueResource
var _time_card_shown: bool = false
## 时段卡是否在展示窗内（QA2-08）：visible 由 _process 按此旗标与
## 手机开合逐帧派生，本旗标只管计时窗口。
var _time_card_active: bool = false

@onready var player: CharacterBody2D = $Player
@onready var prompt_label: Label = $PromptLayer/InteractPrompt
@onready var chapter_card: CanvasLayer = %ChapterCard
@onready var time_card: CanvasLayer = %TimeCard
@onready var end_card: CanvasLayer = %EndCard
@onready var end_hearsay: Label = %EndHearsay
@onready var end_hook: Label = %EndHook
@onready var other_side_card: CanvasLayer = %OtherSideCard
@onready var phone_layer: CanvasLayer = $PhoneLayer
@onready var laozhou_sprite: Sprite2D = $LaozhouSprite
@onready var blackboard_text: Label = %BlackboardText
@onready var station_label: Label = $StationLabel
@onready var hospital_label: Label = $HospitalLabel


func _ready() -> void:
	dialogue_resource = load(DIALOGUE_PATH)
	# 互动提示文案平台自适应（FIX6f U6）：触屏点按口径/键鼠 E 键。
	prompt_label.text = GameUI.interact_prompt_text()
	# 环境声/BGM（P8）：与回合制共用 AudioDirector 映射表（设计第三节）。
	AudioDirector.set_bgm_track("theme")
	AudioDirector.set_ambience("street", 2)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	%EndButton.pressed.connect(_on_end_button_pressed)
	%OtherSideButton.pressed.connect(_on_other_side_button_pressed)
	prompt_label.visible = false
	end_card.visible = false
	other_side_card.visible = false
	time_card.visible = false
	stage = _resume_stage()
	laozhou_sprite.visible = not StoryState.get_flag("ch5_zhou_closed", false)
	blackboard_text.visible = StoryState.get_flag("ch5_board_seen", false) or stage == Stage.BOARD
	blackboard_text.text = BLACKBOARD_TEXT
	_refresh_departure_labels()
	if stage == Stage.ADMIT:
		# 第一幕进入：章节标题卡停留片刻后自动播录取段。
		chapter_card.visible = true
		player.input_locked = true
		await get_tree().create_timer(CHAPTER_CARD_SECONDS).timeout
		chapter_card.visible = false
		intro_done = true
		_play("ch5_admit")
	else:
		# 跨场景/读档恢复：不重播标题卡，直接从当前阶段继续。
		chapter_card.visible = false
		intro_done = true
		if stage == Stage.BUY:
			await get_tree().create_timer(0.6).timeout
			_play("ch5_phone_buy")


## 按旗标恢复阶段（跨场景返回与「继续」读档共用同一口径）。
func _resume_stage() -> int:
	if not StoryState.get_flag("ch5_admit_done", false):
		return Stage.ADMIT
	if not StoryState.get_flag("phone_unlocked", false):
		return Stage.BUY
	if not StoryState.get_flag("ch5_chat_done", false):
		return Stage.FREE
	if not StoryState.get_flag("ch5_zhou_closed", false):
		return Stage.ZHOU
	var station_done: bool = StoryState.get_flag("ch5_station_done", false)
	var hospital_done: bool = StoryState.get_flag("ch5_hospital_done", false)
	if not station_done and not hospital_done:
		return Stage.CHOICE
	if not (station_done and hospital_done):
		return Stage.LATE
	if not StoryState.get_flag("ch5_board_seen", false):
		return Stage.BOARD
	return Stage.LUGGAGE


func _process(_delta: float) -> void:
	var phone_open: bool = phone_layer.panel_open
	player.input_locked = dialogue_active or chapter_finished or phone_open or not intro_done or time_card.visible
	_update_prompt(intro_done and not dialogue_active and not chapter_finished and not phone_open)
	# QA2-08/09：模态卡/手机打开时隐藏地点标签，防卡边透出。
	GameUI.refresh_chapter_spot_labels(self,
		chapter_card.visible or time_card.visible or end_card.visible or other_side_card.visible or phone_open)
	# QA2-08：时段卡展示期间打开手机时先让位（卡的计时照旧，关手机
	# 后若还在展示窗内会重新显形），不再两张卡叠着透字。
	time_card.visible = _time_card_active and not phone_open
	# 聊天收束且手机已放下 → 时段卡切到对撞那天上午，进老周关摊节拍。
	if stage == Stage.FREE and not _time_card_shown and not phone_open and StoryState.get_flag("ch5_chat_done", false):
		_time_card_shown = true
		_show_time_card()


func _show_time_card() -> void:
	_time_card_active = true
	await get_tree().create_timer(CHAPTER_CARD_SECONDS).timeout
	_time_card_active = false
	stage = Stage.ZHOU
	_refresh_departure_labels()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_try_interact()


## 互动提示行（FIX12 章节制同族）：站在有节拍的点位前给互动提
## 示；站在当前阶段无节拍的点位前时给一句弱提示，不再全静默
## （诊断实证：章节街景无节拍点位点按毫无反馈）。判定与节拍推
## 进零改，只补呈现。
func _update_prompt(base_visible: bool) -> void:
	if base_visible and _current_interactable() != null:
		prompt_label.text = GameUI.interact_prompt_text()
		prompt_label.visible = true
		return
	prompt_label.visible = base_visible and _standing_at_spot()
	if prompt_label.visible:
		prompt_label.text = "（这儿眼下没什么事）"


## 玩家是否正站在任一点位范围内（不论当前阶段有无节拍）。
func _standing_at_spot() -> bool:
	for node in get_tree().get_nodes_in_group("interactables"):
		var spot := node as Interactable
		if spot != null and spot.player_inside:
			return true
	return false


func _current_interactable() -> Interactable:
	for node in get_tree().get_nodes_in_group("interactables"):
		var spot := node as Interactable
		if spot != null and spot.player_inside and _beat_title_for(spot.spot_id) != "":
			return spot
	return null


## 地点 + 阶段 → 对话标题。空字符串表示当前阶段此地无节拍。
## 车站/医院两个出发点不在此列（触发场景切换，见 _try_interact）。
func _beat_title_for(spot_id: String) -> String:
	match stage:
		Stage.ZHOU:
			return "ch5_zhou" if spot_id == "repair" else ""
		Stage.BOARD:
			return "ch5_blackboard" if spot_id == "alley" else ""
		Stage.LUGGAGE:
			return "ch5_luggage" if spot_id == "breakfast" else ""
	return ""


func _is_departure_spot(spot_id: String) -> bool:
	if stage == Stage.CHOICE:
		return spot_id == "station" or spot_id == "hospital"
	if stage == Stage.LATE:
		if spot_id == "station":
			return not StoryState.get_flag("ch5_station_done", false)
		if spot_id == "hospital":
			return not StoryState.get_flag("ch5_hospital_done", false)
	return false


func _refresh_departure_labels() -> void:
	var show_both: bool = stage == Stage.CHOICE
	var show_late: bool = stage == Stage.LATE
	station_label.visible = show_both or (show_late and not StoryState.get_flag("ch5_station_done", false))
	hospital_label.visible = show_both or (show_late and not StoryState.get_flag("ch5_hospital_done", false))
	if show_late:
		station_label.text = "赶去车站"
		hospital_label.text = "赶去医院"


func _play(title: String) -> void:
	current_balloon = DialogueManager.show_dialogue_balloon(dialogue_resource, title)
	_configure_balloon(current_balloon)


func _try_interact() -> void:
	if dialogue_active or chapter_finished or not intro_done or phone_layer.panel_open:
		return
	for node in get_tree().get_nodes_in_group("interactables"):
		var spot := node as Interactable
		if spot == null or not spot.player_inside:
			continue
		if _is_departure_spot(spot.spot_id):
			_depart(spot.spot_id)
			return
		var title := _beat_title_for(spot.spot_id)
		if title != "":
			if stage == Stage.BOARD:
				blackboard_text.visible = true
			_play(title)
			return


## 对撞选择：先行的一边记 ch5_first 并置对应旗标，再切场景；
## 晚到的一边旗标在切场景前已由第一边置过，此处只切场景。
## 切场景走 _change_scene_deferred（FIX9 / QA2-01，见该函数注）。
var _departing: bool = false


func _depart(spot_id: String) -> void:
	if _departing:
		return
	_departing = true
	if stage == Stage.CHOICE:
		if spot_id == "station":
			StoryState.set_flag("ch5_first", "station")
			StoryState.set_flag("ch5_farewell", true)
		else:
			StoryState.set_flag("ch5_first", "hospital")
			StoryState.set_flag("ch5_hospital", true)
	if spot_id == "station":
		_change_scene_deferred(STATION_SCENE)
	else:
		_change_scene_deferred(HOSPITAL_SCENE)


## QA2-01 根因修复：点按到达的 interact 事件是在 Player._physics_process
## 内经 Viewport.push_input 同步派发的，若导演在该调用栈内直接
## change_scene_to_file，场景切换会与物理/输入处理中途交错，实测原生
## 段错误（SIGSEGV fault 0x1b8，v1.3.3 章节制五章出发 3/3 复现）。
## 切场景一律 deferred 到闲时执行，旗标仍同步写（口径不变）。
func _change_scene_deferred(path: String) -> void:
	get_tree().call_deferred("change_scene_to_file", path)


## 软门槛呈现同前章：不达标的额外选项根本不显示（接线理由见 street.gd）。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("street_ch5: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	player.input_locked = true


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	player.input_locked = false
	match stage:
		Stage.ADMIT:
			stage = Stage.BUY
			await get_tree().create_timer(0.6).timeout
			if stage == Stage.BUY and not dialogue_active:
				_play("ch5_phone_buy")
		Stage.BUY:
			stage = Stage.FREE
		Stage.ZHOU:
			laozhou_sprite.visible = false
			stage = Stage.CHOICE
			_refresh_departure_labels()
		Stage.BOARD:
			stage = Stage.LUGGAGE
		Stage.LUGGAGE:
			_finish_chapter()


## 章末结算：记完成标记 → 章节入口推进到第六章 → 落盘 → 展示章末卡
## （听说句与钩子按对撞先行的一边分流，v1 定稿）。
func _finish_chapter() -> void:
	stage = Stage.DONE
	chapter_finished = true
	StoryState.set_flag("ch5_done", true)
	SaveSystem.set_current_chapter(6)
	SaveSystem.save_game(0)
	if StoryState.get_flag("ch5_first", "") == "hospital":
		end_hearsay.text = HEARSAY_HOSPITAL_FIRST
		end_hook.text = HOOK_HOSPITAL_FIRST
	else:
		end_hearsay.text = HEARSAY_STATION_FIRST
		end_hook.text = HOOK_STATION_FIRST
	end_card.visible = true
	player.input_locked = true


## 章末卡按钮：二周目先过「另一边 · 五」（青梅数电线杆，v1.1 定稿），
## 一周目直接回标题（机制同前章）。
func _on_end_button_pressed() -> void:
	var is_ngplus: bool = SaveSystem.run_count >= 2 or SaveSystem.new_game_plus
	if is_ngplus:
		end_card.visible = false
		other_side_card.visible = true
	else:
		get_tree().change_scene_to_file(TITLE_SCENE)


func _on_other_side_button_pressed() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE)
