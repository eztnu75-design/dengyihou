extends Node2D
## 第三章「摩托」导演脚本（与前章同一条街，开春夜里：背景精灵带夜色调）。
##
## 流程：章节标题卡「第三章 · 摩托」→ 兄弟三选一 → 巷口弟弟 → 老周往事 →
## 母亲卤蛋 → 深夜座机 → 章末卡 → 回标题。
## 节拍（底本：故事线总纲第三章 + 分支与因果设计 v1/v1.1，对话在 dialogue/chapter3.dialogue）：
##   MEET   修车摊：兄弟与旧摩托登场（ch3_meet → ch3_meet_choice，三选一）：
##          劝他（ch3_advised，无属性）｜沉默陪修（ch3_accompanied + ch3_silence，
##          收敛点 奔波 +1）｜先回摊上（ch3_back_to_stall，收敛点 积蓄 +1）；
##          积蓄门槛选项（积蓄 >= 5）：替他换刹车片（ch3_brake_paid），播完跳回
##          选择菜单重选；护栏：换没换，事故都发生（对方酒驾，与车况无关）。
##          ch2_dream_known 的玩家在开场多一句兄弟的调侃（v1.1 回收排班）。
##   ALLEY  巷口：黑板拼音→算术（开场即显示）；她弟弟捣乱被姐姐揪回去
##          （ch3_alley，qingmei_brother_met）。
##   ZHOU   修车摊：老周往事——当兵回来，连夜骑四十里接未婚妻（ch3_zhou，
##          zhou_backstory）。
##   EGG    早点摊：母亲给来吃东西的兄弟多夹一个卤蛋，钱没收（ch3_egg）。
##   PHONE  早点摊：深夜座机，同学考上外地大学告别（ch3_phone，ch3_classmate_left）。
##   DONE   章末卡（听说句按 ch3_branch 分流 + 钩子），点按钮：一周目直接回标题；
##          二周目（run_count >= 2 或 new_game_plus）先过「另一边 · 三」兄弟视角页。
##
## 兄弟三选一记入 StoryState（ch3_branch = "advise" / "repair" / "stall"）；
## 属性加点同前章范式，写在对话文件的收敛点 mutation 里，本脚本不直接加点。
## 章末会调一次 SaveSystem.save_game(0) 落盘 ch3_done 与全部第三章旗标。

const DIALOGUE_PATH: String = "res://dialogue/chapter3.dialogue"
const TITLE_SCENE: String = "res://scenes/main.tscn"
const CHAPTER_CARD_SECONDS: float = 2.0

const HEARSAY_STALL: String = "（兄弟那晚修车到深夜，他是后来听老周说的——那晚，他先回了摊上。）"
const HEARSAY_OTHER: String = "（摊子那边的备料，他是后来听母亲随口提的——那晚，他没回摊上。）"
const HOOK_LINE: String = "电话挂断之后，夜还很长。"

enum Stage { MEET, ALLEY, ZHOU, EGG, PHONE, DONE }

var stage: int = Stage.MEET
var chapter_finished: bool = false
var intro_done: bool = false
var dialogue_active: bool = false
var current_balloon: CanvasLayer = null
var dialogue_resource: DialogueResource

@onready var player: CharacterBody2D = $Player
@onready var prompt_label: Label = $PromptLayer/InteractPrompt
@onready var chapter_card: CanvasLayer = %ChapterCard
@onready var end_card: CanvasLayer = %EndCard
@onready var end_hearsay: Label = %EndHearsay
@onready var end_hook: Label = %EndHook
@onready var other_side_card: CanvasLayer = %OtherSideCard


func _ready() -> void:
	dialogue_resource = load(DIALOGUE_PATH)
	# 互动提示文案平台自适应（FIX6f U6）：触屏点按口径/键鼠 E 键。
	prompt_label.text = GameUI.interact_prompt_text()
	# 环境声/BGM（P8）：与回合制共用 AudioDirector 映射表（设计第三节）。
	AudioDirector.set_bgm_track("night")
	AudioDirector.set_ambience("street_night", 1)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	%EndButton.pressed.connect(_on_end_button_pressed)
	%OtherSideButton.pressed.connect(_on_other_side_button_pressed)
	# 进货结算（S8 数值草案 v2 回填）：第二章药店进的货（shop_stocked，买入价
	# 积蓄 1），次日支摊卖出后回款积蓄 +2（净 +1，购物设计 v1 的经营小循环）；
	# 一次性旗标 shop_stock_settled，重演与读档不重复结算，新周目旗标清空后可再结。
	if StoryState.get_flag("shop_stocked", false) and not StoryState.get_flag("shop_stock_settled", false):
		StatsSystem.add_stat("积蓄", 2)
		StoryState.set_flag("shop_stock_settled", true)
	prompt_label.visible = false
	end_card.visible = false
	other_side_card.visible = false
	# 章节标题卡：停留片刻后自动收起，期间锁定玩家。
	chapter_card.visible = true
	player.input_locked = true
	await get_tree().create_timer(CHAPTER_CARD_SECONDS).timeout
	chapter_card.visible = false
	player.input_locked = false
	intro_done = true


func _process(_delta: float) -> void:
	_update_prompt(intro_done and not dialogue_active and not chapter_finished)
	# QA2-08/09：模态卡打开时隐藏地点标签，防卡边透出。
	GameUI.refresh_chapter_spot_labels(self,
		chapter_card.visible or end_card.visible or other_side_card.visible)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_try_interact()


## 当前阶段下、玩家正站着的那个可互动点（阶段不匹配的地点不触发、不提示）。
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
func _beat_title_for(spot_id: String) -> String:
	match stage:
		Stage.MEET:
			return "ch3_meet" if spot_id == "repair" else ""
		Stage.ALLEY:
			return "ch3_alley" if spot_id == "alley" else ""
		Stage.ZHOU:
			return "ch3_zhou" if spot_id == "repair" else ""
		Stage.EGG:
			return "ch3_egg" if spot_id == "breakfast" else ""
		Stage.PHONE:
			return "ch3_phone" if spot_id == "breakfast" else ""
	return ""


func _try_interact() -> void:
	if dialogue_active or chapter_finished or not intro_done:
		return
	var target := _current_interactable()
	if target == null:
		return
	var title := _beat_title_for(target.spot_id)
	if title == "":
		return
	# 剧情点音（P8）：摩托点火只挂 meet 开场（刹车片在 meet 对话的选项
	# 段内，段内不配任何音效——静默点③）；座机铃挂 phone 节拍开场。
	if title == "ch3_meet":
		AudioDirector.play_sfx("motorcycle_start")
	elif title == "ch3_phone":
		AudioDirector.play_sfx("phone_ring")
	current_balloon = DialogueManager.show_dialogue_balloon(dialogue_resource, title)
	_configure_balloon(current_balloon)


## 软门槛呈现同前章：不达标的额外选项根本不显示（接线理由见 street.gd）。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("street_ch3: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	player.input_locked = true


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	player.input_locked = false
	match stage:
		Stage.MEET:
			stage = Stage.ALLEY
		Stage.ALLEY:
			stage = Stage.ZHOU
		Stage.ZHOU:
			stage = Stage.EGG
		Stage.EGG:
			stage = Stage.PHONE
		Stage.PHONE:
			_finish_chapter()


## 章末结算：记完成标记 → 章节入口推进到第四章 → 落盘 → 展示章末卡（听说句 + 钩子）。
func _finish_chapter() -> void:
	stage = Stage.DONE
	chapter_finished = true
	StoryState.set_flag("ch3_done", true)
	SaveSystem.set_current_chapter(4)
	SaveSystem.save_game(0)
	end_hearsay.text = HEARSAY_STALL if StoryState.get_flag("ch3_branch", "") == "stall" else HEARSAY_OTHER
	end_hook.text = HOOK_LINE
	end_card.visible = true
	player.input_locked = true


## 章末卡按钮：二周目先过「另一边 · 三」页，一周目直接回标题（机制同前章）。
func _on_end_button_pressed() -> void:
	if SaveSystem.run_count >= 2 or SaveSystem.new_game_plus:
		end_card.visible = false
		other_side_card.visible = true
	else:
		get_tree().change_scene_to_file(TITLE_SCENE)


func _on_other_side_button_pressed() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE)
