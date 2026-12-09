extends Node2D
## 第四章「医院」导演脚本（新场景：县医院走廊，背景整图 hospital_bg）。
##
## 流程：章节标题卡「第四章 · 医院」→ 收拾东西（开场自动播，物品选择）→
## 医生办公室（药真相分线 + 押金分叉）→〔押金不足时〕借钱夜路 → 兄弟走廊 →
## 病房（物品回响 + 开口门槛 + 章末钩子）→ 章末卡 → 回标题。
## 节拍（底本：故事线总纲第四章 + 分支与因果设计 v1/v1.1，对话在 dialogue/chapter4.dialogue）：
##   PACK     开场自动：去医院前带一样东西（ch4_item = cup/passbook/coat）。
##   OFFICE   护士站：药真相按 ch1_medicine_seen × shop_bought_med 分线；
##            积蓄 >= 5 当场交齐押金（ch4_deposit_paid），否则进 BORROW。
##   BORROW   护士站再互动：借钱三选一（ch4_borrow_from），三线共用父亲糖葫芦尾
##            （ch4_father_seen），回医院交押金后同样置 ch4_deposit_paid。
##   CORRIDOR 走廊长椅：兄弟送饭最后出场（ch4_brother）。
##   WARD     病房：物品回响 + 母亲小节拍 + 开口门槛（ch4_spoke_fear）+ 钩子句。
##   DONE     章末卡（听说句按是否撞见父亲分流 + 钩子）；点按钮：一周目直接回标题；
##            二周目且本章向老周借过钱（v1.1：另一边·四为借钱线限定，且是老周视角）
##            先过「另一边 · 四」老周视角页。
##
## 属性加点同前章范式，写在对话文件的收敛点 mutation 里，本脚本不直接加点。
## 章末会调一次 SaveSystem.save_game(0) 落盘 ch4_done 与全部第四章旗标。

const DIALOGUE_PATH: String = "res://dialogue/chapter4.dialogue"
const TITLE_SCENE: String = "res://scenes/main.tscn"
const CHAPTER_CARD_SECONDS: float = 2.0

const HEARSAY_FATHER: String = "（这一夜借钱的路上，他撞见了那个人。这件事，他谁都没提。）"
const HEARSAY_PAID: String = "（押金是当场交齐的。这一夜，他没出门，也没欠下谁的人情。）"
const HOOK_LINE: String = "「等你考上大学，妈就享福了。」——她说完，自己先笑了。"

enum Stage { PACK, OFFICE, BORROW, CORRIDOR, WARD, DONE }

var stage: int = Stage.PACK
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
## 母亲医院期版（P2）：只在病房段（Stage.WARD）站在病房门边。
@onready var mother_hospital_sprite: Sprite2D = $MotherHospitalSprite


func _ready() -> void:
	dialogue_resource = load(DIALOGUE_PATH)
	# 互动提示文案平台自适应（FIX6f U6）：触屏点按口径/键鼠 E 键。
	prompt_label.text = GameUI.interact_prompt_text()
	# 环境声/BGM（P8）：与回合制共用 AudioDirector 映射表（设计第三节）。
	AudioDirector.set_bgm_track("hospital")
	AudioDirector.set_ambience("hospital", 1)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	%EndButton.pressed.connect(_on_end_button_pressed)
	%OtherSideButton.pressed.connect(_on_other_side_button_pressed)
	prompt_label.visible = false
	end_card.visible = false
	other_side_card.visible = false
	# 章节标题卡：停留片刻后自动收起，期间锁定玩家；收起后自动播开场（收拾东西）。
	chapter_card.visible = true
	player.input_locked = true
	await get_tree().create_timer(CHAPTER_CARD_SECONDS).timeout
	chapter_card.visible = false
	intro_done = true
	_play("ch4_pack")


func _process(_delta: float) -> void:
	_update_prompt(intro_done and not dialogue_active and not chapter_finished)
	mother_hospital_sprite.visible = stage == Stage.WARD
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
## PACK 阶段由导演自动播，不走互动点。
func _beat_title_for(spot_id: String) -> String:
	match stage:
		Stage.OFFICE:
			return "ch4_doctor" if spot_id == "office" else ""
		Stage.BORROW:
			return "ch4_borrow" if spot_id == "office" else ""
		Stage.CORRIDOR:
			return "ch4_brother" if spot_id == "bench" else ""
		Stage.WARD:
			return "ch4_ward" if spot_id == "ward" else ""
	return ""


func _play(title: String) -> void:
	current_balloon = DialogueManager.show_dialogue_balloon(dialogue_resource, title)
	_configure_balloon(current_balloon)


func _try_interact() -> void:
	if dialogue_active or chapter_finished or not intro_done:
		return
	var target := _current_interactable()
	if target == null:
		return
	var title := _beat_title_for(target.spot_id)
	if title == "":
		return
	_play(title)


## 软门槛呈现同前章：不达标的额外选项根本不显示（接线理由见 street.gd）。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("street_ch4: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	player.input_locked = true


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	player.input_locked = false
	match stage:
		Stage.PACK:
			stage = Stage.OFFICE
		Stage.OFFICE:
			# 押金在医生段末当场交齐 → 直接去走廊；没交齐 → 先走借钱线。
			stage = Stage.CORRIDOR if StoryState.get_flag("ch4_deposit_paid", false) else Stage.BORROW
		Stage.BORROW:
			stage = Stage.CORRIDOR
		Stage.CORRIDOR:
			stage = Stage.WARD
		Stage.WARD:
			_finish_chapter()


## 章末结算：记完成标记 → 章节入口推进到第五章 → 落盘 → 展示章末卡（听说句 + 钩子）。
func _finish_chapter() -> void:
	stage = Stage.DONE
	chapter_finished = true
	StoryState.set_flag("ch4_done", true)
	SaveSystem.set_current_chapter(5)
	SaveSystem.save_game(0)
	end_hearsay.text = HEARSAY_FATHER if StoryState.get_flag("ch4_father_seen", false) else HEARSAY_PAID
	end_hook.text = HOOK_LINE
	end_card.visible = true
	player.input_locked = true


## 章末卡按钮：二周目且本章向老周借过钱才过「另一边 · 四」（v1.1 借钱线限定），
## 其余情况直接回标题（机制同前章）。
func _on_end_button_pressed() -> void:
	var is_ngplus: bool = SaveSystem.run_count >= 2 or SaveSystem.new_game_plus
	if is_ngplus and StoryState.get_flag("ch4_borrow_from", "") == "zhou":
		end_card.visible = false
		other_side_card.visible = true
	else:
		get_tree().change_scene_to_file(TITLE_SCENE)


func _on_other_side_button_pressed() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE)
