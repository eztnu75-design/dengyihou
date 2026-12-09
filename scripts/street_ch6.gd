extends Node2D
## 第六章「以后」街景枢纽导演（主线最后一章；与前章同一条街，几年以后：
## 背景精灵带褪色冷调，母亲精灵缺席——摊子还在，人不在了，留白）。
##
## 本章是时间蒙太奇：街景（枢纽）/ 医院（scripts/street_ch6_hospital.gd，
## 探望兄弟）/ 老屋（scripts/street_ch6_room.gd，存折 + 伴侣三选一）三场景，
## 跨场景进度全靠 StoryState 旗标，本导演每次进入街景时按旗标恢复阶段
## （口径同第五章：只恢复全局状态，从当前阶段继续）。
##
## 流程：章节标题卡「第六章 · 以后」→ 开场（自动：时间跳跃 + 杯子落灰 +
## 父亲两态）→ 求职蒙太奇（早点摊旧址）→ 同学聚餐（同地点续段）→ 老周收束
## （修车摊：青梅近况 + 「少等」）→ 黑板一瞥（巷口）→ 出发去医院探望 →
## 回老屋（存折 + 伴侣三选一）→ 手机回望（青梅群发 / 兄弟冻结）→ 章末卡。
## 节拍底本：故事线总纲第六章与支线全集 + 分支与因果设计 v1.1 + 多结局
## 设计 v1（本章只置 ending_partner，结局结算不在本章），对话在
## dialogue/chapter6.dialogue，聊天在 scripts/phone_ui.gd 第六章模式。
##
## 【结局接入（S7 已落地）】章末 _finish_chapter() 在落盘前调
## EndingSystem.settle() 做六结局结算（置 ending_id / game_completed），
## current_chapter 保持 6 不推进（通关后入口仍为 6，口径见 README）。
## 章末卡去向被结局流程替换：章末卡按钮 →（二周目先过「另一边 · 六」）→
## 结局尾声分页卡（EndingCard，正文在 scripts/ending_system.gd）→
## 回响清单场景（scenes/echo_list.tscn）→ 标题。

const DIALOGUE_PATH: String = "res://dialogue/chapter6.dialogue"
const TITLE_SCENE: String = "res://scenes/main.tscn"
const HOSPITAL_SCENE: String = "res://scenes/act6_hospital.tscn"
const ROOM_SCENE: String = "res://scenes/act6_room.tscn"
const ECHO_LIST_SCENE: String = "res://scenes/echo_list.tscn"
const CHAPTER_CARD_SECONDS: float = 2.0
## E-F 尾声最后一页（蒸汽定格）：继续按钮延迟出现的秒数（多结局设计 v1 定稿「多留三秒」）。
const ENDING_F_HOLD_SECONDS: float = 3.0

const HEARSAY_LINE: String = "（六个年头的事，到这里先告一段落。他记得的，总比说出口的多得多。）"
const HOOK_LINE: String = "「以后」这个词，他现在听见，心里会先顿一下。"
const PHONE_HINT: String = "（打开手机，看看这几年的聊天。）"

const OTHER_SIDE_A: String = "她见过他站在教室后门外的样子，也见过他书包里那本书。\n她早就知道，自己有时候像一个人。\n她决定不问那个人是谁。"
const OTHER_SIDE_B: String = "她脾气直，什么话都当面说。\n只有一件事她从没问过：那只搪瓷杯，为什么谁都不能碰。\n她决定不问了。日子，还得往前过。"
const OTHER_SIDE_C: String = "她什么都好，也什么都看得出来。\n她早就知道，他心里有一块地方，自己进不去。\n她决定不问了——不是原谅，是选了另一种过法。"

enum Stage { OPEN, JOB, DINNER, ZHOU, BOARD, VISIT, ROOM, PHONE, DONE }

var stage: int = Stage.OPEN
var chapter_finished: bool = false
var intro_done: bool = false
var dialogue_active: bool = false
var current_balloon: CanvasLayer = null
var dialogue_resource: DialogueResource
## 结局尾声分页状态（S7）：ending_id 在 _finish_chapter 结算时定下。
var ending_id: String = ""
var ending_pages: Array = []
var ending_page: int = 0
var _ending_show_token: int = 0

@onready var player: CharacterBody2D = $Player
@onready var prompt_label: Label = $PromptLayer/InteractPrompt
@onready var chapter_card: CanvasLayer = %ChapterCard
@onready var end_card: CanvasLayer = %EndCard
@onready var end_hearsay: Label = %EndHearsay
@onready var end_hook: Label = %EndHook
@onready var other_side_card: CanvasLayer = %OtherSideCard
@onready var other_side_body: Label = %OtherSideBody
@onready var ending_card: CanvasLayer = %EndingCard
@onready var ending_title: Label = %EndingTitle
@onready var ending_body: Label = %EndingBody
@onready var ending_next_button: Button = %EndingNextButton
@onready var phone_layer: CanvasLayer = $PhoneLayer
@onready var hospital_label: Label = $HospitalLabel
@onready var home_label: Label = $HomeLabel
@onready var stage_hint: Label = %StageHint


func _ready() -> void:
	dialogue_resource = load(DIALOGUE_PATH)
	# 互动提示文案平台自适应（FIX6f U6）：触屏点按口径/键鼠 E 键。
	prompt_label.text = GameUI.interact_prompt_text()
	# 环境声/BGM（P8）：与回合制共用 AudioDirector 映射表（设计第三节）。
	AudioDirector.set_bgm_track("theme")
	AudioDirector.set_ambience("street", 3)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	%EndButton.pressed.connect(_on_end_button_pressed)
	%OtherSideButton.pressed.connect(_on_other_side_button_pressed)
	%EndingNextButton.pressed.connect(_on_ending_next_pressed)
	prompt_label.visible = false
	end_card.visible = false
	other_side_card.visible = false
	ending_card.visible = false
	# 网购按摩仪订单补挂（S8）：五章没亲手下单的玩家，订单在时间跳跃里
	# 已经存在（下单时她还在）——进六章街景时挂上，物流随本章节拍推进。
	ShopSystem.ensure_massager_order()
	stage = _resume_stage()
	_refresh_departure_labels()
	_refresh_stage_hint()
	if stage == Stage.OPEN:
		# 第一幕进入：章节标题卡停留片刻后自动播开场（时间跳跃）。
		chapter_card.visible = true
		player.input_locked = true
		await get_tree().create_timer(CHAPTER_CARD_SECONDS).timeout
		chapter_card.visible = false
		intro_done = true
		_play("ch6_open")
	elif stage == Stage.DONE:
		# 全部节拍已完成但章末卡未确认（重演/读档回到街景）：直接补章末卡。
		chapter_card.visible = false
		intro_done = true
		_finish_chapter()
	else:
		# 跨场景/读档恢复：不重播标题卡，直接从当前阶段继续。
		chapter_card.visible = false
		intro_done = true


## 按旗标恢复阶段（跨场景返回与「继续」读档共用同一口径）。
func _resume_stage() -> int:
	if not StoryState.get_flag("ch6_open_done", false):
		return Stage.OPEN
	if not StoryState.get_flag("ch6_job_done", false):
		return Stage.JOB
	if not StoryState.get_flag("ch6_dinner_done", false):
		return Stage.DINNER
	if not StoryState.get_flag("ch6_zhou_done", false):
		return Stage.ZHOU
	if not StoryState.get_flag("ch6_board6_seen", false):
		return Stage.BOARD
	if not StoryState.get_flag("ch6_visit_done", false):
		return Stage.VISIT
	if not StoryState.get_flag("ch6_partner_done", false):
		return Stage.ROOM
	if not (StoryState.get_flag("ch6_qingmei_mass_seen", false) and StoryState.get_flag("ch6_brother_frozen_seen", false)):
		return Stage.PHONE
	return Stage.DONE


func _process(_delta: float) -> void:
	var phone_open: bool = phone_layer.panel_open
	player.input_locked = dialogue_active or chapter_finished or phone_open or not intro_done
	_update_prompt(intro_done and not dialogue_active and not chapter_finished and not phone_open)
	# QA2-08/09：模态卡/手机打开时隐藏地点标签，防卡边透出。
	GameUI.refresh_chapter_spot_labels(self,
		chapter_card.visible or end_card.visible or other_side_card.visible or ending_card.visible or phone_open)
	# 手机回望：两条聊天都看过且手机已放下 → 章末结算。
	if stage == Stage.PHONE and not phone_open and not dialogue_active and not chapter_finished:
		if StoryState.get_flag("ch6_qingmei_mass_seen", false) and StoryState.get_flag("ch6_brother_frozen_seen", false):
			_finish_chapter()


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
		if spot != null and spot.player_inside and (_beat_title_for(spot.spot_id) != "" or _is_departure_spot(spot.spot_id)):
			return spot
	return null


## 地点 + 阶段 → 对话标题。空字符串表示当前阶段此地无节拍。
## 医院/老屋两个出发点不在此列（触发场景切换，见 _try_interact）。
func _beat_title_for(spot_id: String) -> String:
	match stage:
		Stage.JOB:
			return "ch6_grad_job" if spot_id == "breakfast" else ""
		Stage.DINNER:
			return "ch6_dinner" if spot_id == "breakfast" else ""
		Stage.ZHOU:
			return "ch6_zhou" if spot_id == "repair" else ""
		Stage.BOARD:
			return "ch6_blackboard" if spot_id == "alley" else ""
	return ""


func _is_departure_spot(spot_id: String) -> bool:
	if stage == Stage.VISIT:
		return spot_id == "hospital"
	if stage == Stage.ROOM:
		return spot_id == "home"
	return false


func _refresh_departure_labels() -> void:
	hospital_label.visible = stage == Stage.VISIT
	home_label.visible = stage == Stage.ROOM


func _refresh_stage_hint() -> void:
	stage_hint.visible = stage == Stage.PHONE
	stage_hint.text = PHONE_HINT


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
			_play(title)
			return


## 切场景走 _change_scene_deferred（FIX9 / QA2-01，见该函数注）。
var _departing: bool = false


func _depart(spot_id: String) -> void:
	if _departing:
		return
	_departing = true
	if spot_id == "hospital":
		_change_scene_deferred(HOSPITAL_SCENE)
	else:
		_change_scene_deferred(ROOM_SCENE)


## QA2-01 根因修复（同 street_ch5）：点按到达的 interact 在
## Player._physics_process 内经 push_input 同步派发，在物理步调用栈内
## 直接 change_scene_to_file 会原生段错误；切场景一律 deferred 到闲时。
func _change_scene_deferred(path: String) -> void:
	get_tree().call_deferred("change_scene_to_file", path)


## 软门槛呈现同前章：不达标的额外选项根本不显示（接线理由见 street.gd）。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("street_ch6: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	player.input_locked = true


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	player.input_locked = false
	# 网购物流推进（S8）：每个街景节拍结束，在途订单走一格（不用真实时间）。
	var _massager_done_before: bool = ShopSystem.massager_finished()
	var _radio_delivered_before: bool = ShopSystem.radio_delivered()
	ShopSystem.advance_logistics()
	# 物流到达音（P8）：状态在本步跨过「已退回/已送达」才响一声。
	if (ShopSystem.massager_finished() and not _massager_done_before) \
			or (ShopSystem.radio_delivered() and not _radio_delivered_before):
		AudioDirector.play_sfx("shop_arrive")
	match stage:
		Stage.OPEN:
			stage = Stage.JOB
		Stage.JOB:
			stage = Stage.DINNER
		Stage.DINNER:
			stage = Stage.ZHOU
		Stage.ZHOU:
			stage = Stage.BOARD
		Stage.BOARD:
			stage = Stage.VISIT
			_refresh_departure_labels()


## 章末结算：记完成标记 → 结局结算（S7）→ 落盘 → 展示章末卡。
## current_chapter 保持 6 不推进：通关后入口仍为 6——「继续」即带着通关
## 存档重演第六章并重播结算；开新周目走 SaveSystem.start_new_game
## （标题 NG+ 入口属 S9，本章不处理）。
func _finish_chapter() -> void:
	stage = Stage.DONE
	chapter_finished = true
	StoryState.set_flag("ch6_done", true)
	ending_id = EndingSystem.settle()
	SaveSystem.set_current_chapter(6)
	SaveSystem.save_game(0)
	end_hearsay.text = HEARSAY_LINE
	end_hook.text = HOOK_LINE
	end_card.visible = true
	# 章末卡是全屏模态：PHONE 阶段提示（StageHint）不再透出卡后
	# （FIX9 覆盖通关实测，QA2-08 同类）。
	stage_hint.visible = false
	player.input_locked = true


## 章末卡按钮：二周目先过「另一边 · 六」（伴侣视角：她决定不问；
## 正文按 ending_partner 三线分版，v1.1 定稿方向），其余（含一周目）
## 进结局尾声（S7 替换了原「直接回标题」的去向）。
func _on_end_button_pressed() -> void:
	var is_ngplus: bool = SaveSystem.run_count >= 2 or SaveSystem.new_game_plus
	if is_ngplus:
		match StoryState.get_flag("ending_partner", ""):
			"A":
				other_side_body.text = OTHER_SIDE_A
			"B":
				other_side_body.text = OTHER_SIDE_B
			_:
				other_side_body.text = OTHER_SIDE_C
		end_card.visible = false
		other_side_card.visible = true
	else:
		_begin_ending()


func _on_other_side_button_pressed() -> void:
	_begin_ending()


## 结局尾声（S7）：分页卡播 ending_system 的尾声正文，播完去回响清单页。
func _begin_ending() -> void:
	# 尾声配乐（MUS1c）：先静默、后极轻入结局版单次播放（回合制同口径）。
	AudioDirector.play_ending()
	if ending_id == "":
		ending_id = String(StoryState.get_flag("ending_id", "C"))
	ending_pages = EndingSystem.epilogue_pages(ending_id)
	ending_page = 0
	ending_title.text = "结局 · %s" % EndingSystem.ending_title(ending_id)
	end_card.visible = false
	other_side_card.visible = false
	ending_card.visible = true
	player.input_locked = true
	_show_ending_page()


func _show_ending_page() -> void:
	# REV-L8：与回合枢纽共用 GameUI.show_ending_page（原两份逐字相同）。
	_ending_show_token = GameUI.show_ending_page(
		ending_body, ending_next_button, ending_pages, ending_page,
		_ending_show_token)
	var is_last: bool = ending_page >= ending_pages.size() - 1
	if is_last and ending_id == "F":
		# E-F 最后一页：画面在蒸汽上多停三秒，按钮延迟出现（设计定稿）。
		ending_next_button.visible = false
		var token: int = _ending_show_token
		await get_tree().create_timer(ENDING_F_HOLD_SECONDS).timeout
		if token == _ending_show_token and is_instance_valid(ending_next_button):
			ending_next_button.visible = true
	else:
		ending_next_button.visible = true


func _on_ending_next_pressed() -> void:
	if ending_page < ending_pages.size() - 1:
		ending_page += 1
		_show_ending_page()
	else:
		get_tree().change_scene_to_file(ECHO_LIST_SCENE)
