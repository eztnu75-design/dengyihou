extends Node2D
## 第五章车站子场景导演（新场景：小站站台，背景整图 station_bg）。
##
## 进入后按对撞先行方向与奔波质地自动播对应节拍（对话在
## dialogue/chapter5.dialogue），播完置 ch5_station_done 并回街景枢纽：
##   先行车站 + 奔波 >= 5 → ch5_farewell_full（发车前赶到，完整告别，
##     青梅立绘在场；开口门槛与弟弟线回收在对话内）。
##   先行车站 + 奔波 < 5  → ch5_farewell_window（车刚开，只看见车窗里
##     她抬手，无对话菜单；她在车里，立绘不出现）。
##   先行医院（晚到）     → ch5_station_late（站台已空）。
## 她都走，区别只是那句话说没说上（v1.1 质地门槛总则）。

const DIALOGUE_PATH: String = "res://dialogue/chapter5.dialogue"
const STREET_SCENE: String = "res://scenes/act5_street.tscn"
const INTRO_SECONDS: float = 1.2

var dialogue_active: bool = false
var intro_done: bool = false
var current_balloon: CanvasLayer = null
var dialogue_resource: DialogueResource

@onready var player: CharacterBody2D = $Player
@onready var intro_card: CanvasLayer = %IntroCard
@onready var qingmei_sprite: Sprite2D = $QingmeiSprite


func _process(_delta: float) -> void:
	# QA2-08/09：开场卡打开时隐藏地点标签，防卡边透出。
	GameUI.refresh_chapter_spot_labels(self, intro_card.visible)


func _ready() -> void:
	dialogue_resource = load(DIALOGUE_PATH)
	# 环境声/BGM（P8）：与回合制共用 AudioDirector 映射表（设计第三节）。
	AudioDirector.set_bgm_track("theme")
	AudioDirector.set_ambience("station", 2)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	var first: String = StoryState.get_flag("ch5_first", "")
	var full: bool = first == "station" and StatsSystem.get_stat("奔波") >= 5
	qingmei_sprite.visible = full
	intro_card.visible = true
	player.input_locked = true
	await get_tree().create_timer(INTRO_SECONDS).timeout
	intro_card.visible = false
	intro_done = true
	if first == "station":
		# 发车判定点汽笛（P8）：赶上车的两版才响；晚到版站台已空，不响。
		AudioDirector.play_sfx("train_whistle")
		_play("ch5_farewell_full" if full else "ch5_farewell_window")
	else:
		_play("ch5_station_late")


func _play(title: String) -> void:
	current_balloon = DialogueManager.show_dialogue_balloon(dialogue_resource, title)
	_configure_balloon(current_balloon)


## 软门槛呈现同前章：不达标的额外选项根本不显示（接线理由见 street.gd）。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("street_ch5_station: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	player.input_locked = true


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	StoryState.set_flag("ch5_station_done", true)
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file(STREET_SCENE)
