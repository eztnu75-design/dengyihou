extends Node2D
## 第一章「清晨」导演脚本（早点摊街口）。
##
## 流程：章节标题卡「第一章 · 清晨」→ 按节拍顺序互动推进 → 章末结算卡 → 回标题。
## 节拍（底本：定调样章及其分支标注，对话在 dialogue/chapter1.dialogue）：
##   STALL   早点摊：清晨支摊、蓝搪瓷杯（ch1_stall）
##   LAOZHOU 修车摊：老周「等啥等」固定演出，无分支、不可选（ch1_laozhou）
##   PHONE   早点摊：同学来电「没事」，报喜不报忧性格点，普通细节（ch1_phone）
##   CHOICE  时间取舍：早点摊 = 留摊（分支 A，ch1_branch_a）；
##           巷口 = 去听青梅讲题（分支 B，ch1_branch_b）。选择即走位，走过去按 E 确认。
##   BRANCH  分支对话播放中；结束即章末结算。
##   DONE    章末卡展示中（听说句 + 钩子 + 「第一章 完」+ 章末小字），点按钮：
##           一周目直接回标题；二周目（run_count >= 2 或 new_game_plus）先过
##           「另一边 · 一」母亲视角页（B10），再回标题。
##
## 支摊阶段另有一个一次性环境查看（B2b 铁盒）：STALL 阶段在早点摊处第一次按 E
## 先看铁盒（ch1_box 段，置 ch1_box_seen 后不再触发），不占节拍、不推进阶段，
## 第二次按 E 才进支摊正段。后续章节做环境查看照此范式（一次性小段 + 旗标防重复）。
##
## 分支与成长：分支记入 StoryState（ch1_branch）；属性加点不在本脚本，
## 写在对话文件的 mutation 里（StatsSystem.add_stat），后续章节照此挂点。
## 章末会调一次 SaveSystem.save_game(0) 把章末状态（stats / flags / 周目）真正落盘。

const DIALOGUE_PATH: String = "res://dialogue/chapter1.dialogue"
const TITLE_SCENE: String = "res://scenes/main.tscn"
const CHAPTER_CARD_SECONDS: float = 2.0

const HEARSAY_A: String = "（巷口那边的讲题声，他是后来听街坊说起的——那天早上，他没去。）"
const HEARSAY_B: String = "（摊子那边的忙乱，他是后来听母亲随口提的——那天早上，他不在。）"
const HOOK_LINE: String = "那板药到底是什么，他没问出口。"

enum Stage { STALL, LAOZHOU, PHONE, CHOICE, BRANCH, DONE }

var stage: int = Stage.STALL
## 支摊阶段的铁盒环境查看是否正在播放（播放中不推进节拍阶段）。
var box_view_active: bool = false
## "A" = 留摊帮母亲 / "B" = 去巷口听讲题；未选择时为空。
var branch: String = ""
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
	AudioDirector.set_bgm_track("street")
	AudioDirector.set_ambience("street", 1)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	%EndButton.pressed.connect(_on_end_button_pressed)
	%OtherSideButton.pressed.connect(_on_other_side_button_pressed)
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


## 当前阶段下、玩家正站着的那个可互动点（阶段不匹配的地点不触发、不提示）。
func _current_interactable() -> Interactable:
	for node in get_tree().get_nodes_in_group("interactables"):
		var spot := node as Interactable
		if spot != null and spot.player_inside and _beat_title_for(spot.spot_id) != "":
			return spot
	return null


## 地点 + 阶段 → 对话标题。空字符串表示当前阶段此地无节拍。
## 支摊阶段未看过铁盒时，早点摊先返回铁盒环境查看段（一次性，不推进阶段）。
func _beat_title_for(spot_id: String) -> String:
	match stage:
		Stage.STALL:
			if spot_id != "breakfast":
				return ""
			return "ch1_box" if not StoryState.get_flag("ch1_box_seen", false) else "ch1_stall"
		Stage.LAOZHOU:
			return "ch1_laozhou" if spot_id == "repair" else ""
		Stage.PHONE:
			return "ch1_phone" if spot_id == "breakfast" else ""
		Stage.CHOICE:
			if spot_id == "breakfast":
				return "ch1_branch_a"
			if spot_id == "alley":
				return "ch1_branch_b"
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
	if title == "ch1_box":
		box_view_active = true
	if stage == Stage.CHOICE:
		branch = "A" if target.spot_id == "breakfast" else "B"
		StoryState.set_flag("ch1_branch", branch)
		stage = Stage.BRANCH
	current_balloon = DialogueManager.show_dialogue_balloon(dialogue_resource, title)
	_configure_balloon(current_balloon)


## 软门槛呈现（设计定案 2026-12-01）：属性不达标的额外选项直接不显示，而不是置灰——
## 玩家不知道自己错过了什么，正如主角不知道。
## Dialogue Manager 的条件回应（[if ... /]）只算出 DialogueResponse.is_allowed，
## 是否隐藏由回应菜单的 hide_failed_responses 决定，故每次开气泡时在这里打开。
## TODO(ui): 换自制气泡时把这个设置搬进气泡场景本身，不再逐次接线。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("street: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	player.input_locked = true


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	player.input_locked = false
	# 铁盒环境查看播完不推进节拍：阶段留在 STALL，下一次互动进支摊正段。
	if box_view_active:
		box_view_active = false
		return
	match stage:
		Stage.STALL:
			stage = Stage.LAOZHOU
		Stage.LAOZHOU:
			stage = Stage.PHONE
		Stage.PHONE:
			stage = Stage.CHOICE
		Stage.BRANCH:
			_finish_chapter()


## 章末结算：记完成标记 → 章节入口推进到第二章 → 调存档接口记录章末 → 展示章末卡（听说句 + 钩子）。
func _finish_chapter() -> void:
	stage = Stage.DONE
	chapter_finished = true
	StoryState.set_flag("ch1_done", true)
	SaveSystem.set_current_chapter(2)
	SaveSystem.save_game(0)
	end_hearsay.text = HEARSAY_A if branch == "A" else HEARSAY_B
	end_hook.text = HOOK_LINE
	end_card.visible = true
	player.input_locked = true


## 章末卡按钮：二周目先过「另一边」页，一周目直接回标题（B10）。
## NG+ 判定以 SaveSystem 现有字段为准：run_count >= 2 或 new_game_plus 为 true。
func _on_end_button_pressed() -> void:
	if SaveSystem.run_count >= 2 or SaveSystem.new_game_plus:
		end_card.visible = false
		other_side_card.visible = true
	else:
		get_tree().change_scene_to_file(TITLE_SCENE)


func _on_other_side_button_pressed() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE)
