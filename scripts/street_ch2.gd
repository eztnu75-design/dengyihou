extends Node2D
## 第二章「巷口」导演脚本（与第一章同一条街，傍晚时段：背景精灵带暖色调）。
##
## 流程：章节标题卡「第二章 · 巷口」→ 顺序选择 → 药店购物 → 巷口主对话 → 章末卡 → 回标题。
## 节拍（底本：故事线总纲第二章 + 分支与因果设计 v1.1，对话在 dialogue/chapter2.dialogue）：
##   FIRST    顺序选择（走位即选择，两边都经历、信息量不同）：
##            巷口 = 先去巷口（ch2_teach_full，看全讲题过程，收敛点 察言 +1）；
##            早点摊 = 先回家（ch2_home_first，母亲包子小节拍，收敛点 奔波 +1）。
##   SECOND   去另一边：先巷口 → 回家短节拍（ch2_home_after）；
##            先回家 → 巷口收尾（ch2_teach_brief，只剩写满的黑板，无加点）。
##   PHARMACY 药店（新地点）：简易货架三件货（贵药 / 师范招考书 / 摊用进货），
##            货币即积蓄；离开药店才推进（购物系统首落地，见购物与手机系统设计 v1）。
##   MAIN     巷口主对话（ch2_main）：双软门槛（察言 ≥3 藏书 ch2_book_seen /
##            开口 ≥5 问梦想 ch2_dream_known）+ 送书选项（买过书且开口 ≥5，
##            ch2_book_given）；段末即章末钩子（她说明年还在这儿）。
##   DONE     章末卡（「第二章 完」+ 章末小字），点按钮：一周目直接回标题；
##            二周目（run_count >= 2 或 new_game_plus）先过「另一边 · 二」青梅视角页。
##
## 顺序记入 StoryState（ch2_order = "alley" / "home"）；属性加点同第一章范式，
## 写在对话文件的收敛点 mutation 里，本脚本不直接加点（购物扣积蓄除外，走 StatsSystem）。
## 章末会调一次 SaveSystem.save_game(0) 落盘 ch2_done 与全部第二章旗标。

const DIALOGUE_PATH: String = "res://dialogue/chapter2.dialogue"
const TITLE_SCENE: String = "res://scenes/main.tscn"
const CHAPTER_CARD_SECONDS: float = 2.0

const MED_PRICE: int = 2
const BOOK_PRICE: int = 1
const STOCK_PRICE: int = 1

const END_LINE: String = "巷口的粉笔灰味儿，还留在他的袖口上。"

enum Stage { FIRST, SECOND, PHARMACY, MAIN, DONE }

var stage: int = Stage.FIRST
## "alley" = 先去巷口 / "home" = 先回家；未选择时为空。
var order: String = ""
var chapter_finished: bool = false
var intro_done: bool = false
var dialogue_active: bool = false
var shop_open: bool = false
var current_balloon: CanvasLayer = null
var dialogue_resource: DialogueResource

@onready var player: CharacterBody2D = $Player
@onready var prompt_label: Label = $PromptLayer/InteractPrompt
@onready var chapter_card: CanvasLayer = %ChapterCard
@onready var end_card: CanvasLayer = %EndCard
@onready var end_hearsay: Label = %EndHearsay
@onready var end_hook: Label = %EndHook
@onready var other_side_card: CanvasLayer = %OtherSideCard
@onready var blackboard_text: Label = %BlackboardText
@onready var shop_card: CanvasLayer = %ShopCard
@onready var shop_savings: Label = %ShopSavings
@onready var shop_status: Label = %ShopStatus
@onready var buy_med_button: Button = %BuyMedButton
@onready var buy_book_button: Button = %BuyBookButton
@onready var buy_stock_button: Button = %BuyStockButton


func _ready() -> void:
	GameUI.float_low_anchor = false
	dialogue_resource = load(DIALOGUE_PATH)
	# 互动提示文案平台自适应（FIX6f U6）：触屏点按口径/键鼠 E 键。
	prompt_label.text = GameUI.interact_prompt_text()
	# 环境声/BGM（P8）：与回合制共用 AudioDirector 映射表（设计第三节）。
	# BGM（MUS1c）：本章为单一街景（无独立学校场景段），随第一/二章
	# 日间行走 street 变体；学校变体只在回合制学校点位在场时命中。
	AudioDirector.set_bgm_track("street")
	AudioDirector.set_ambience("street", 1)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	%EndButton.pressed.connect(_on_end_button_pressed)
	%OtherSideButton.pressed.connect(_on_other_side_button_pressed)
	buy_med_button.pressed.connect(func() -> void: _buy("med"))
	buy_book_button.pressed.connect(func() -> void: _buy("book"))
	buy_stock_button.pressed.connect(func() -> void: _buy("stock"))
	%ShopLeaveButton.pressed.connect(_close_shop)
	# 药店面板 UI 规范（FIX4a，与枢纽药店同口径）：购买键高 ≥64、
	# 离开键走统一返回键（文案与位置已在 tscn 定版）。
	for buy_btn: Button in [buy_med_button, buy_book_button, buy_stock_button]:
		GameUI.style_button(buy_btn)
		buy_btn.custom_minimum_size = Vector2(0, GameUI.SIZE_MAIN_ACTION_H)
	GameUI.style_back_button(%ShopLeaveButton)
	prompt_label.visible = false
	end_card.visible = false
	other_side_card.visible = false
	shop_card.visible = false
	blackboard_text.visible = false
	# 章节标题卡：停留片刻后自动收起，期间锁定玩家。
	chapter_card.visible = true
	player.input_locked = true
	await get_tree().create_timer(CHAPTER_CARD_SECONDS).timeout
	chapter_card.visible = false
	player.input_locked = false
	intro_done = true


func _process(_delta: float) -> void:
	_update_prompt(intro_done and not dialogue_active and not shop_open and not chapter_finished)
	# QA2-08/09：模态卡/药店面板打开时隐藏地点标签，防卡边透出。
	GameUI.refresh_chapter_spot_labels(self,
		chapter_card.visible or end_card.visible or other_side_card.visible or shop_card.visible)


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


## 地点 + 阶段 → 对话标题。空字符串表示当前阶段此地无节拍；
## 药店阶段在药店返回虚拟标题 "shop"（不开对话、开货架面板）。
func _beat_title_for(spot_id: String) -> String:
	match stage:
		Stage.FIRST:
			if spot_id == "alley":
				return "ch2_teach_full"
			if spot_id == "breakfast":
				return "ch2_home_first"
		Stage.SECOND:
			if order == "alley" and spot_id == "breakfast":
				return "ch2_home_after"
			if order == "home" and spot_id == "alley":
				return "ch2_teach_brief"
		Stage.PHARMACY:
			return "shop" if spot_id == "pharmacy" else ""
		Stage.MAIN:
			return "ch2_main" if spot_id == "alley" else ""
	return ""


func _try_interact() -> void:
	if dialogue_active or shop_open or chapter_finished or not intro_done:
		return
	var target := _current_interactable()
	if target == null:
		return
	var title := _beat_title_for(target.spot_id)
	if title == "":
		return
	if title == "shop":
		_open_shop()
		return
	if stage == Stage.FIRST:
		order = "alley" if target.spot_id == "alley" else "home"
		StoryState.set_flag("ch2_order", order)
	# 讲题段（全程/收尾）开始时，黑板上出现拼音内容，之后保持可见。
	if title == "ch2_teach_full" or title == "ch2_teach_brief":
		blackboard_text.visible = true
	current_balloon = DialogueManager.show_dialogue_balloon(dialogue_resource, title)
	_configure_balloon(current_balloon)


## 软门槛呈现同第一章：不达标的额外选项根本不显示（接线理由见 street.gd）。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("street_ch2: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


# --- 药店货架 ---

func _open_shop() -> void:
	shop_open = true
	shop_card.visible = true
	# QA2-10：购药浮字改走下方中央，避开商店卡顶部 ←返回 条。
	GameUI.float_low_anchor = true
	player.input_locked = true
	shop_status.text = "药店师傅把柜台擦了擦：要点什么？"
	_refresh_shop()


func _close_shop() -> void:
	shop_open = false
	shop_card.visible = false
	GameUI.float_low_anchor = false
	player.input_locked = false
	if stage == Stage.PHARMACY:
		stage = Stage.MAIN


func _buy(item: String) -> void:
	var price: int = 0
	var flag: String = ""
	var done_text: String = ""
	match item:
		"med":
			price = MED_PRICE
			flag = "shop_bought_med"
			done_text = "买了那盒好药。贵是贵，药师傅说这个见效快。"
		"book":
			price = BOOK_PRICE
			flag = "shop_book_bought"
			done_text = "买了师范招考书。新书的塑封还没拆。"
		"stock":
			price = STOCK_PRICE
			flag = "shop_stocked"
			done_text = "进了些面粉和鸡蛋，明早支摊能用。"
	if StoryState.get_flag(flag, false):
		return
	if StatsSystem.get_stat("积蓄") < price:
		shop_status.text = "积蓄不够。师傅把东西又放回了架子上。"
		return
	StatsSystem.add_stat("积蓄", -price)
	StoryState.set_flag(flag, true)
	shop_status.text = done_text
	_refresh_shop()


func _refresh_shop() -> void:
	shop_savings.text = "积蓄：%d" % StatsSystem.get_stat("积蓄")
	buy_med_button.disabled = StoryState.get_flag("shop_bought_med", false)
	buy_med_button.text = "贵药（积蓄 -%d）%s" % [MED_PRICE, "（已买）" if buy_med_button.disabled else ""]
	buy_book_button.disabled = StoryState.get_flag("shop_book_bought", false)
	buy_book_button.text = "师范招考书（积蓄 -%d）%s" % [BOOK_PRICE, "（已买）" if buy_book_button.disabled else ""]
	buy_stock_button.disabled = StoryState.get_flag("shop_stocked", false)
	buy_stock_button.text = "摊用进货：面粉鸡蛋（积蓄 -%d）%s" % [STOCK_PRICE, "（已买）" if buy_stock_button.disabled else ""]


# --- 对话与章末 ---

func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	player.input_locked = true


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	player.input_locked = false
	match stage:
		Stage.FIRST:
			stage = Stage.SECOND
		Stage.SECOND:
			stage = Stage.PHARMACY
		Stage.MAIN:
			_finish_chapter()


## 章末结算：记完成标记 → 章节入口推进到第三章 → 落盘 → 展示章末卡（钩子已在主对话段末，此处放收尾句）。
func _finish_chapter() -> void:
	stage = Stage.DONE
	chapter_finished = true
	StoryState.set_flag("ch2_done", true)
	SaveSystem.set_current_chapter(3)
	SaveSystem.save_game(0)
	end_hearsay.text = END_LINE
	end_hook.text = ""
	end_card.visible = true
	player.input_locked = true


## 章末卡按钮：二周目先过「另一边 · 二」页，一周目直接回标题（机制同第一章）。
func _on_end_button_pressed() -> void:
	if SaveSystem.run_count >= 2 or SaveSystem.new_game_plus:
		end_card.visible = false
		other_side_card.visible = true
	else:
		get_tree().change_scene_to_file(TITLE_SCENE)


func _on_other_side_button_pressed() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE)
